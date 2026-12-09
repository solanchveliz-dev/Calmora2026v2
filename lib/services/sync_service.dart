import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../db/database_helper.dart';
import '../sesion.dart';
import '../utils/uuid.dart';
import 'supabase_service.dart';

enum FaseSync { desactivada, inactiva, sincronizando, ok, sinConexion, error }

class EstadoSync {
  final FaseSync fase;
  final int pendientes;
  final int conError;
  final DateTime? ultima;
  final String? mensaje;

  const EstadoSync(this.fase,
      {this.pendientes = 0, this.conError = 0, this.ultima, this.mensaje});

  EstadoSync copia(
          {FaseSync? fase, int? pendientes, int? conError, DateTime? ultima, String? mensaje}) =>
      EstadoSync(fase ?? this.fase,
          pendientes: pendientes ?? this.pendientes,
          conError: conError ?? this.conError,
          ultima: ultima ?? this.ultima,
          mensaje: mensaje);

  String get texto => switch (fase) {
        FaseSync.desactivada => 'Solo en este dispositivo',
        FaseSync.inactiva => pendientes > 0 ? '$pendientes cambios por subir' : 'Esperando',
        FaseSync.sincronizando => 'Sincronizando…',
        FaseSync.ok => pendientes > 0 ? '$pendientes cambios por subir' : 'Todo sincronizado',
        FaseSync.sinConexion => pendientes > 0
            ? 'Sin conexión · $pendientes cambios guardados en el celular'
            : 'Sin conexión',
        FaseSync.error => 'Error al sincronizar',
      };
}

/// Cómo se guarda cada tabla local en Supabase.
class _Spec {
  final String remota;
  final Set<String> booleanas;
  final String conflicto;
  const _Spec(this.remota, {this.booleanas = const {}, this.conflicto = 'id'});
}

/// Sincronización offline-first entre SQLite y Supabase (PostgreSQL).
///
/// 1. Todo se guarda primero en SQLite y se anota en `cola_sincronizacion`.
/// 2. Con internet: se DESCARGAN los cambios de la nube (incremental por
///    updated_at) y luego se SUBEN las operaciones pendientes.
/// 3. Conflictos: gana la versión con el updated_at más reciente.
/// 4. Los UUID evitan duplicados; las eliminaciones viajan como deleted_at.
class SyncService with WidgetsBindingObserver {
  SyncService._();
  static final SyncService instancia = SyncService._();

  static const _specs = {
    'registros_estres': _Spec('registros_estres'),
    'sesiones': _Spec('sesiones'),
    'pulsera': _Spec('pulsera',
        booleanas: {'conectada', 'alerta_vibracion'}, conflicto: 'usuario_id'),
    'preferencias': _Spec('preferencias',
        booleanas: {
          'musica', 'respiracion', 'videos', 'vibracion',
          'notif_general', 'notif_alertas', 'notif_recordatorios',
          'notif_consejos', 'notif_novedades',
          'perm_bluetooth', 'perm_notificaciones', 'perm_actividad',
        },
        conflicto: 'usuario_id'),
    'diario_emocional': _Spec('diario_emocional'),
    'favoritos': _Spec('favoritos', conflicto: 'usuario_id,tipo_recurso,recurso_id'),
    'agenda_academica': _Spec('agenda_academica', booleanas: {'completado'}),
    'notificaciones': _Spec('notificaciones', booleanas: {'leida'}),
  };

  /// Columnas de fecha "local" (sin zona horaria) que se normalizan.
  static const _fechasLocales = {'fecha', 'ultima_sync'};

  final _db = DatabaseHelper.instancia;
  final estado = ValueNotifier(const EstadoSync(FaseSync.desactivada));

  Timer? _espera;
  Timer? _contadores;
  Timer? _periodico;
  Future<EstadoSync>? _enCurso;
  DateTime? _ultima;

  bool get _habilitada =>
      SupabaseService.disponible &&
      SupabaseService.usuario != null &&
      Sesion.activa &&
      !Sesion.esInvitado &&
      Sesion.remoteId == SupabaseService.usuario!.id;

  /// Se llama una vez al iniciar la app.
  void iniciar() {
    DatabaseHelper.alEncolar = programar;
    WidgetsBinding.instance.addObserver(this);
    _periodico = Timer.periodic(const Duration(minutes: 3), (_) => sincronizar());
  }

  void detener() {
    _periodico?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) sincronizar();
  }

  /// Programa una sincronización 2 s después del último cambio local.
  void programar() {
    _espera?.cancel();
    _espera = Timer(const Duration(seconds: 2), sincronizar);
    // El contador se actualiza una sola vez aunque se encolen muchas filas.
    _contadores?.cancel();
    _contadores = Timer(const Duration(milliseconds: 400), _actualizarContadores);
  }

  void reiniciarEstado() {
    _ultima = null;
    estado.value = EstadoSync(_habilitada ? FaseSync.inactiva : FaseSync.desactivada);
    unawaited(_actualizarContadores());
  }

  Future<void> _actualizarContadores() async {
    if (!Sesion.activa) return;
    final p = await _db.contarPendientes(Sesion.id);
    final e = await _db.contarConError(Sesion.id);
    estado.value = estado.value.copia(pendientes: p, conError: e, mensaje: estado.value.mensaje);
  }

  /// Sincroniza ahora (si ya hay una en curso, devuelve esa misma).
  Future<EstadoSync> sincronizar() => _enCurso ??= _sincronizar().whenComplete(() {
        _enCurso = null;
      });

  Future<EstadoSync> _sincronizar() async {
    if (!_habilitada) {
      estado.value = const EstadoSync(FaseSync.desactivada);
      return estado.value;
    }
    final local = Sesion.id;
    final uid = SupabaseService.usuario!.id;
    estado.value = estado.value.copia(fase: FaseSync.sincronizando);
    try {
      await _descargarPerfil(local, uid);
      var cambios = false;
      for (final tabla in _specs.keys) {
        cambios = await _descargar(tabla, local, uid) || cambios;
      }
      await _db.encolarHuerfanos(local);
      final errores = await _subir(local, uid);
      _ultima = DateTime.now();
      if (cambios) Sesion.avisarCambios();
      final p = await _db.contarPendientes(local);
      final e = await _db.contarConError(local);
      estado.value = EstadoSync(
        errores == null ? FaseSync.ok : FaseSync.error,
        pendientes: p,
        conError: e,
        ultima: _ultima,
        mensaje: errores,
      );
    } catch (e) {
      final p = await _db.contarPendientes(local);
      estado.value = EstadoSync(
        SupabaseService.esErrorDeRed(e) ? FaseSync.sinConexion : FaseSync.error,
        pendientes: p,
        ultima: _ultima,
        mensaje: SupabaseService.mensaje(e),
      );
    }
    return estado.value;
  }

  // ----------------------------------------------------------- DESCARGA

  Future<void> _descargarPerfil(int local, String uid) async {
    final p = await SupabaseService.cliente
        .from('perfiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    if (p == null) return;
    final pendientes = await _db.operacionesPendientes(local);
    if (pendientes.any((o) => o['tabla'] == 'usuarios')) return; // gana lo local
    final u = await _db.obtenerUsuario(local);
    if (u == null) return;
    final nuevo = u.copyWith(
      nombre: (p['nombre'] as String?)?.trim().isNotEmpty == true ? p['nombre'] as String : null,
      consentimiento: p['consentimiento'] as bool?,
    );
    await _db.actualizarUsuario(nuevo, encolar: false);
    if (Sesion.activa && Sesion.id == local) Sesion.usuario = nuevo;
  }

  /// Descarga incremental de una tabla. Devuelve true si hubo cambios.
  Future<bool> _descargar(String tabla, int local, String uid) async {
    final spec = _specs[tabla]!;
    final desde = await _db.ultimaDescarga(local, tabla);
    var consulta = SupabaseService.cliente.from(spec.remota).select().eq('usuario_id', uid);
    if (desde != null) consulta = consulta.gt('updated_at', desde);
    final List<Map<String, dynamic>> filas =
        await consulta.order('updated_at', ascending: true).limit(1000);
    if (filas.isEmpty) return false;

    final unoAUno = DatabaseHelper.tablasUnoAUno.contains(tabla);
    String? maxFecha;
    for (final r in filas) {
      final uuid = r['id'] as String;
      final remotaFecha = DateTime.parse(r['updated_at'] as String);
      maxFecha = r['updated_at'] as String;

      final actual = unoAUno
          ? await _db.filaPorUsuario(tabla, local)
          : await _db.filaPorUuid(tabla, uuid);

      if (r['deleted_at'] != null) {
        if (actual != null && !unoAUno) {
          await _db.eliminarRemoto(tabla, uuid);
          await _db.descartarOperaciones(local, tabla, uuid);
        }
        continue;
      }

      // Conflicto: si hay un cambio local más reciente, gana el local.
      if (actual != null && actual['sync_status'] == 'pendiente') {
        final fechaLocal = DateTime.tryParse(actual['updated_at'] as String? ?? '');
        if (fechaLocal != null && fechaLocal.isAfter(remotaFecha)) continue;
      }
      await _db.aplicarRemoto(tabla, _aLocal(tabla, r, local));
      if (actual != null) {
        await _db.descartarOperaciones(local, tabla, actual['uuid'] as String? ?? uuid);
      }
      await _db.descartarOperaciones(local, tabla, uuid);
    }
    if (maxFecha != null) await _db.guardarUltimaDescarga(local, tabla, maxFecha);
    return true;
  }

  Map<String, Object?> _aLocal(String tabla, Map<String, dynamic> r, int local) {
    final spec = _specs[tabla]!;
    final m = <String, Object?>{};
    r.forEach((k, v) {
      if (k == 'id' || k == 'usuario_id' || k == 'created_at' || k == 'deleted_at') return;
      if (spec.booleanas.contains(k)) {
        m[k] = v == true ? 1 : 0;
      } else if (_fechasLocales.contains(k) && v is String) {
        m[k] = DateTime.parse(v).toIso8601String();
      } else {
        m[k] = v;
      }
    });
    m['uuid'] = r['id'];
    m['usuario_id'] = local;
    m['sync_status'] = 'sincronizado';
    return m;
  }

  // -------------------------------------------------------------- SUBIDA

  Map<String, dynamic> _aRemoto(String tabla, Map<String, Object?> fila, String uid) {
    final spec = _specs[tabla]!;
    final m = <String, dynamic>{};
    fila.forEach((k, v) {
      if (k == 'id' || k == 'uuid' || k == 'sync_status' || k == 'usuario_id') return;
      m[k] = spec.booleanas.contains(k) ? (v == 1 || v == true) : v;
    });
    m['id'] = fila['uuid'];
    m['usuario_id'] = uid;
    m['updated_at'] = fila['updated_at'] ?? ahoraUtc();
    m['deleted_at'] = null;
    return m;
  }

  /// Sube la cola. Devuelve null si todo salió bien o el mensaje de error.
  Future<String?> _subir(int local, String uid) async {
    final ops = await _db.operacionesPendientes(local);
    if (ops.isEmpty) return null;
    final cliente = SupabaseService.cliente;
    String? error;

    // 1. Perfil (usuarios → perfiles).
    final opsPerfil = ops.where((o) => o['tabla'] == 'usuarios').toList();
    if (opsPerfil.isNotEmpty) {
      final u = await _db.obtenerUsuario(local);
      if (u != null) {
        await cliente.from('perfiles').upsert({
          'id': uid,
          'nombre': u.nombre,
          'correo': u.correo,
          'consentimiento': u.consentimiento,
          'foto': u.foto,
          'updated_at': ahoraUtc(),
        });
      }
      await _db.completarOperaciones(opsPerfil.map((o) => o['id'] as int).toList());
    }

    // 2. UPSERT agrupados por tabla (una petición por tabla y por bloque).
    for (final tabla in _specs.keys) {
      final spec = _specs[tabla]!;
      final delTabla =
          ops.where((o) => o['tabla'] == tabla && o['operacion'] == 'UPSERT').toList();
      if (delTabla.isEmpty) continue;
      final porUuid = <String, List<int>>{};
      for (final o in delTabla) {
        porUuid.putIfAbsent(o['registro_uuid'] as String, () => []).add(o['id'] as int);
      }
      final filas = <Map<String, dynamic>>[];
      final idsOps = <int>[];
      final uuids = <String>[];
      final huerfanas = <int>[];
      for (final e in porUuid.entries) {
        final fila = await _db.filaPorUuid(tabla, e.key);
        if (fila == null) {
          huerfanas.addAll(e.value); // se borró después: lo resuelve el DELETE
          continue;
        }
        filas.add(_aRemoto(tabla, fila, uid));
        idsOps.addAll(e.value);
        uuids.add(e.key);
      }
      await _db.completarOperaciones(huerfanas);
      for (var i = 0; i < filas.length; i += 200) {
        final fin = (i + 200).clamp(0, filas.length);
        final bloque = filas.sublist(i, fin);
        final ids = bloque.map((f) => f['id'] as String).toSet();
        final opsBloque = <int>[
          for (final e in porUuid.entries)
            if (ids.contains(e.key)) ...e.value
        ];
        try {
          await cliente.from(spec.remota).upsert(bloque, onConflict: spec.conflicto);
          await _db.completarOperaciones(opsBloque);
          for (final u in ids) {
            await _db.marcarSincronizado(tabla, u);
          }
        } on PostgrestException catch (e) {
          error = SupabaseService.mensaje(e);
          await _db.fallarOperaciones(opsBloque, e.message);
        }
      }
    }

    // 3. DELETE → deleted_at en la nube (los demás celulares lo borran).
    for (final o in ops.where((o) => o['operacion'] == 'DELETE')) {
      final tabla = o['tabla'] as String;
      final spec = _specs[tabla];
      if (spec == null) continue;
      final contenido = jsonDecode(o['contenido_json'] as String? ?? '{}') as Map;
      final ahora = ahoraUtc();
      try {
        var q = cliente
            .from(spec.remota)
            .update({'deleted_at': ahora, 'updated_at': ahora}).eq('usuario_id', uid);
        if (tabla == 'favoritos') {
          q = q
              .eq('tipo_recurso', contenido['tipo_recurso'] as String)
              .eq('recurso_id', contenido['recurso_id'] as String);
        } else if (!DatabaseHelper.tablasUnoAUno.contains(tabla)) {
          q = q.eq('id', o['registro_uuid'] as String);
        }
        await q;
        await _db.completarOperaciones([o['id'] as int]);
      } on PostgrestException catch (e) {
        error = SupabaseService.mensaje(e);
        await _db.fallarOperaciones([o['id'] as int], e.message);
      }
    }
    return error;
  }

  /// Reintenta las operaciones que fallaron.
  Future<EstadoSync> reintentarErrores() async {
    if (Sesion.activa) await _db.reiniciarErrores(Sesion.id);
    return sincronizar();
  }
}
