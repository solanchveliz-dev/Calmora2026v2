import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/bienestar.dart';
import '../models/modelos.dart';
import '../utils/uuid.dart';

/// Acceso único (singleton) a la base de datos local "calmora.db".
///
/// Versión 2 (offline-first):
/// - Las contraseñas ya no se guardan aquí: las gestiona Supabase Auth.
/// - Cada tabla sincronizable tiene `uuid` (id estable entre SQLite y
///   Supabase), `updated_at` y `sync_status`.
/// - Cada INSERT / UPDATE / DELETE se registra en `cola_sincronizacion`
///   para subirse a Supabase cuando haya internet.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instancia = DatabaseHelper._();

  static const version = 2;

  /// Tablas que se sincronizan con Supabase (además de usuarios ↔ perfiles).
  static const tablasSync = [
    'registros_estres',
    'sesiones',
    'pulsera',
    'preferencias',
    'diario_emocional',
    'favoritos',
    'agenda_academica',
    'notificaciones',
  ];

  /// Tablas con una sola fila por usuario (se identifican por usuario_id).
  static const tablasUnoAUno = {'pulsera', 'preferencias'};

  /// Se llama cada vez que se encola una operación (SyncService la usa
  /// para programar la sincronización).
  static VoidCallback? alEncolar;

  Database? _db;
  Future<Database> get db async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), 'calmora.db');
    return openDatabase(
      ruta,
      version: version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _crear,
      onUpgrade: _migrar,
    );
  }

  // ================================================================ ESQUEMA

  Future<void> _crear(Database db, int version) async {
    await db.execute('''
      CREATE TABLE usuarios(
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre         TEXT NOT NULL,
        correo         TEXT NOT NULL UNIQUE,
        remote_id      TEXT,
        foto           TEXT,
        consentimiento INTEGER NOT NULL DEFAULT 0 CHECK (consentimiento IN (0, 1)),
        creado         TEXT NOT NULL,
        updated_at     TEXT
      )''');

    await db.execute('''
      CREATE TABLE registros_estres(
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid        TEXT,
        usuario_id  INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        nivel       INTEGER NOT NULL CHECK (nivel BETWEEN 0 AND 100),
        estado      TEXT NOT NULL CHECK (estado IN ('Tranquilo', 'Moderado', 'Alto')),
        nota        TEXT,
        fecha       TEXT NOT NULL,
        updated_at  TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pendiente'
      )''');

    await db.execute('''
      CREATE TABLE sesiones(
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid          TEXT,
        usuario_id    INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        tipo          TEXT NOT NULL CHECK (tipo IN ('Respiración', 'Música', 'Vibración', 'Video')),
        duracion_seg  INTEGER NOT NULL DEFAULT 0 CHECK (duracion_seg >= 0),
        animo_antes   INTEGER CHECK (animo_antes BETWEEN 1 AND 5),
        animo_despues INTEGER CHECK (animo_despues BETWEEN 1 AND 5),
        comentario    TEXT,
        nivel_antes   TEXT,
        nivel_despues TEXT,
        fecha         TEXT NOT NULL,
        updated_at    TEXT,
        sync_status   TEXT NOT NULL DEFAULT 'pendiente'
      )''');

    await db.execute('''
      CREATE TABLE pulsera(
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid             TEXT,
        usuario_id       INTEGER NOT NULL UNIQUE REFERENCES usuarios(id) ON DELETE CASCADE,
        nombre           TEXT NOT NULL DEFAULT 'Calmora Band',
        conectada        INTEGER NOT NULL DEFAULT 0,
        bateria          INTEGER NOT NULL DEFAULT 0 CHECK (bateria BETWEEN 0 AND 100),
        intensidad       INTEGER NOT NULL DEFAULT 70 CHECK (intensidad BETWEEN 0 AND 100),
        ritmo            TEXT NOT NULL DEFAULT 'Suave',
        ultima_sync      TEXT,
        umbral_alerta    INTEGER NOT NULL DEFAULT 65 CHECK (umbral_alerta BETWEEN 35 AND 95),
        alerta_vibracion INTEGER NOT NULL DEFAULT 1,
        updated_at       TEXT,
        sync_status      TEXT NOT NULL DEFAULT 'pendiente'
      )''');

    await db.execute('''
      CREATE TABLE preferencias(
        usuario_id          INTEGER PRIMARY KEY REFERENCES usuarios(id) ON DELETE CASCADE,
        uuid                TEXT,
        musica              INTEGER NOT NULL DEFAULT 1,
        respiracion         INTEGER NOT NULL DEFAULT 1,
        videos              INTEGER NOT NULL DEFAULT 1,
        vibracion           INTEGER NOT NULL DEFAULT 1,
        notif_general       INTEGER NOT NULL DEFAULT 1,
        notif_alertas       INTEGER NOT NULL DEFAULT 1,
        notif_recordatorios INTEGER NOT NULL DEFAULT 1,
        notif_consejos      INTEGER NOT NULL DEFAULT 1,
        notif_novedades     INTEGER NOT NULL DEFAULT 0,
        perm_bluetooth      INTEGER NOT NULL DEFAULT 1,
        perm_notificaciones INTEGER NOT NULL DEFAULT 1,
        perm_actividad      INTEGER NOT NULL DEFAULT 1,
        updated_at          TEXT,
        sync_status         TEXT NOT NULL DEFAULT 'pendiente'
      )''');

    await db.execute('''
      CREATE TABLE frases(
        id    INTEGER PRIMARY KEY,
        texto TEXT NOT NULL,
        autor TEXT NOT NULL
      )''');

    await db.execute(
        'CREATE INDEX idx_registros_usuario_fecha ON registros_estres(usuario_id, fecha)');
    await db.execute(
        'CREATE INDEX idx_sesiones_usuario_fecha ON sesiones(usuario_id, fecha)');

    await _crearIndicesSync(db, ['registros_estres', 'sesiones', 'pulsera', 'preferencias']);
    await db.execute(
        'CREATE UNIQUE INDEX idx_usuarios_remote ON usuarios(remote_id)');
    await _crearTablasV2(db);
  }

  /// Tablas nuevas de la versión 2.
  Future<void> _crearTablasV2(Database db) async {
    await db.execute('''
      CREATE TABLE diario_emocional(
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid        TEXT,
        usuario_id  INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        emocion     TEXT NOT NULL CHECK (emocion IN ('Feliz', 'Tranquilo', 'Motivado',
                      'Cansado', 'Ansioso', 'Estresado', 'Triste', 'Enojado')),
        intensidad  INTEGER NOT NULL CHECK (intensidad BETWEEN 1 AND 5),
        motivo      TEXT,
        descripcion TEXT,
        fecha       TEXT NOT NULL,
        updated_at  TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pendiente'
      )''');

    await db.execute('''
      CREATE TABLE favoritos(
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid         TEXT,
        usuario_id   INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        tipo_recurso TEXT NOT NULL CHECK (tipo_recurso IN ('frase', 'video', 'musica')),
        recurso_id   TEXT NOT NULL,
        titulo       TEXT NOT NULL,
        subtitulo    TEXT,
        imagen_url   TEXT,
        url          TEXT,
        fecha        TEXT NOT NULL,
        updated_at   TEXT,
        sync_status  TEXT NOT NULL DEFAULT 'pendiente',
        UNIQUE (usuario_id, tipo_recurso, recurso_id)
      )''');

    await db.execute('''
      CREATE TABLE agenda_academica(
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid         TEXT,
        usuario_id   INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        titulo       TEXT NOT NULL CHECK (length(trim(titulo)) > 0),
        descripcion  TEXT,
        tipo         TEXT NOT NULL CHECK (tipo IN ('Examen', 'Tarea', 'Exposición',
                       'Entrega de proyecto', 'Horario de estudio', 'Pausa de descanso')),
        fecha_evento TEXT NOT NULL,
        hora         TEXT,
        prioridad    TEXT NOT NULL DEFAULT 'Media' CHECK (prioridad IN ('Alta', 'Media', 'Baja')),
        completado   INTEGER NOT NULL DEFAULT 0 CHECK (completado IN (0, 1)),
        updated_at   TEXT,
        sync_status  TEXT NOT NULL DEFAULT 'pendiente'
      )''');

    await db.execute('''
      CREATE TABLE notificaciones(
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid        TEXT,
        usuario_id  INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        titulo      TEXT NOT NULL,
        mensaje     TEXT,
        tipo        TEXT NOT NULL DEFAULT 'sistema'
                      CHECK (tipo IN ('alerta', 'recordatorio', 'agenda', 'consejo', 'sistema')),
        leida       INTEGER NOT NULL DEFAULT 0 CHECK (leida IN (0, 1)),
        referencia  TEXT,
        fecha       TEXT NOT NULL,
        updated_at  TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pendiente'
      )''');

    // Solo local: operaciones pendientes de subir a Supabase.
    await db.execute('''
      CREATE TABLE cola_sincronizacion(
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        usuario_id     INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        tabla          TEXT NOT NULL,
        registro_uuid  TEXT NOT NULL,
        operacion      TEXT NOT NULL CHECK (operacion IN ('UPSERT', 'DELETE')),
        contenido_json TEXT,
        intentos       INTEGER NOT NULL DEFAULT 0,
        estado         TEXT NOT NULL DEFAULT 'pendiente' CHECK (estado IN ('pendiente', 'error')),
        ultimo_error   TEXT,
        fecha          TEXT NOT NULL
      )''');

    // Solo local: última descarga de cada tabla (sincronización incremental).
    await db.execute('''
      CREATE TABLE sync_estado(
        usuario_id      INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
        tabla           TEXT NOT NULL,
        ultima_descarga TEXT,
        PRIMARY KEY (usuario_id, tabla)
      )''');

    // Solo local: caché de respuestas de APIs (cuidar la cuota de YouTube).
    await db.execute('''
      CREATE TABLE cache_api(
        clave     TEXT PRIMARY KEY,
        contenido TEXT NOT NULL,
        fecha     TEXT NOT NULL
      )''');

    await db.execute(
        'CREATE INDEX idx_diario_usuario_fecha ON diario_emocional(usuario_id, fecha)');
    await db.execute(
        'CREATE INDEX idx_agenda_usuario_fecha ON agenda_academica(usuario_id, fecha_evento)');
    await db.execute(
        'CREATE INDEX idx_notif_usuario_fecha ON notificaciones(usuario_id, fecha)');
    await db.execute(
        'CREATE INDEX idx_cola_usuario ON cola_sincronizacion(usuario_id, id)');
    await _crearIndicesSync(
        db, ['diario_emocional', 'favoritos', 'agenda_academica', 'notificaciones']);
  }

  Future<void> _crearIndicesSync(Database db, List<String> tablas) async {
    for (final t in tablas) {
      await db.execute('CREATE UNIQUE INDEX IF NOT EXISTS idx_${t}_uuid ON $t(uuid)');
    }
  }

  /// Migración v1 → v2 sin perder información.
  Future<void> _migrar(Database db, int anterior, int nueva) async {
    if (anterior < 2) {
      // 1. Columnas de sincronización en las tablas existentes.
      for (final t in ['registros_estres', 'sesiones', 'pulsera', 'preferencias']) {
        await db.execute('ALTER TABLE $t ADD COLUMN uuid TEXT');
        await db.execute('ALTER TABLE $t ADD COLUMN updated_at TEXT');
        await db.execute(
            "ALTER TABLE $t ADD COLUMN sync_status TEXT NOT NULL DEFAULT 'pendiente'");
        // UUID estable para cada fila que ya existía.
        final filas = await db.query(t, columns: ['rowid']);
        final ahora = ahoraUtc();
        for (final f in filas) {
          await db.update(t, {'uuid': uuidV4(), 'updated_at': ahora},
              where: 'rowid = ?', whereArgs: [f['rowid']]);
        }
      }
      await _crearIndicesSync(db, ['registros_estres', 'sesiones', 'pulsera', 'preferencias']);

      // 2. Configuración de alertas de la pulsera.
      await db.execute('ALTER TABLE pulsera ADD COLUMN umbral_alerta INTEGER NOT NULL '
          'DEFAULT 65 CHECK (umbral_alerta BETWEEN 35 AND 95)');
      await db.execute(
          'ALTER TABLE pulsera ADD COLUMN alerta_vibracion INTEGER NOT NULL DEFAULT 1');

      // 3. Usuarios: id remoto de Supabase y fin de las contraseñas locales.
      await db.execute('ALTER TABLE usuarios ADD COLUMN remote_id TEXT');
      await db.execute('ALTER TABLE usuarios ADD COLUMN updated_at TEXT');
      await db.execute(
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_usuarios_remote ON usuarios(remote_id)');
      try {
        // SQLite 3.35+ (Android 14+) permite borrar la columna.
        await db.execute('ALTER TABLE usuarios DROP COLUMN password');
      } catch (_) {
        // En versiones anteriores se vacía: ya no queda ningún hash guardado.
        await db.execute("UPDATE usuarios SET password = ''");
      }

      // 4. Tablas nuevas.
      await _crearTablasV2(db);
    }
  }

  // ===================================================== ESCRITURA + COLA

  bool? _hayPassword;

  /// En celulares con SQLite antiguo la columna password sigue existiendo
  /// (vacía) y es NOT NULL: hay que mandarle '' al insertar.
  Future<bool> _columnaPassword(DatabaseExecutor d) async {
    if (_hayPassword != null) return _hayPassword!;
    final cols = await d.rawQuery('PRAGMA table_info(usuarios)');
    return _hayPassword = cols.any((c) => c['name'] == 'password');
  }

  Future<void> _encolar(DatabaseExecutor d, String tabla, String uuid, String operacion,
      Map<String, Object?> contenido, int usuarioId) async {
    await d.insert('cola_sincronizacion', {
      'usuario_id': usuarioId,
      'tabla': tabla,
      'registro_uuid': uuid,
      'operacion': operacion,
      'contenido_json': jsonEncode(contenido),
      'intentos': 0,
      'estado': 'pendiente',
      'fecha': ahoraUtc(),
    });
    alEncolar?.call();
  }

  /// INSERT que además registra la operación en la cola.
  Future<int> _insertar(String tabla, Map<String, Object?> datos,
      {DatabaseExecutor? ex,
      bool encolar = true,
      ConflictAlgorithm? conflicto}) async {
    final d = ex ?? await db;
    final fila = Map<String, Object?>.from(datos)
      ..['uuid'] = datos['uuid'] ?? uuidV4()
      ..['updated_at'] = datos['updated_at'] ?? ahoraUtc()
      ..['sync_status'] = 'pendiente';
    final id = await d.insert(tabla, fila, conflictAlgorithm: conflicto);
    if (encolar) {
      await _encolar(d, tabla, fila['uuid'] as String, 'UPSERT', fila,
          fila['usuario_id'] as int);
    }
    return id;
  }

  /// UPDATE que marca las filas como pendientes y las encola.
  Future<int> _actualizar(String tabla, Map<String, Object?> datos, String where,
      List<Object?> args, {DatabaseExecutor? ex}) async {
    final d = ex ?? await db;
    final cambios = Map<String, Object?>.from(datos)
      ..remove('uuid')
      ..['updated_at'] = ahoraUtc()
      ..['sync_status'] = 'pendiente';
    final n = await d.update(tabla, cambios, where: where, whereArgs: args);
    if (n > 0) {
      for (final f in await d.query(tabla, where: where, whereArgs: args)) {
        final uuid = f['uuid'] as String?;
        if (uuid != null) {
          await _encolar(d, tabla, uuid, 'UPSERT', f, f['usuario_id'] as int);
        }
      }
    }
    return n;
  }

  /// DELETE real en SQLite + operación DELETE en la cola (en Supabase se
  /// marca deleted_at para que los otros celulares también lo borren).
  Future<int> _eliminar(String tabla, String where, List<Object?> args,
      {DatabaseExecutor? ex}) async {
    final d = ex ?? await db;
    final filas = await d.query(tabla, where: where, whereArgs: args);
    final n = await d.delete(tabla, where: where, whereArgs: args);
    for (final f in filas) {
      final uuid = f['uuid'] as String?;
      if (uuid != null) {
        await _encolar(d, tabla, uuid, 'DELETE', f, f['usuario_id'] as int);
      }
    }
    return n;
  }

  // ================================================================ USUARIOS

  Future<bool> existeCorreo(String correo, {int? excepto}) async {
    final d = await db;
    final r = await d.query('usuarios',
        columns: ['id'],
        where: excepto == null ? 'correo = ?' : 'correo = ? AND id <> ?',
        whereArgs: excepto == null
            ? [correo.trim().toLowerCase()]
            : [correo.trim().toLowerCase(), excepto],
        limit: 1);
    return r.isNotEmpty;
  }

  /// CREATE: usuario local con su pulsera y preferencias por defecto.
  ///
  /// [filasNuevas] = true cuando la cuenta es nueva (se suben a la nube).
  /// Si el usuario ya existía en Supabase (inicio de sesión en otro celular)
  /// las filas por defecto se crean con una fecha antigua para que la copia
  /// de la nube las reemplace al sincronizar.
  Future<Usuario> insertarUsuario(String nombre, String correo,
      {String? remoteId, bool filasNuevas = true, bool consentimiento = false}) async {
    final d = await db;
    final conPassword = await _columnaPassword(d);
    final id = await d.transaction((txn) async {
      final id = await txn.insert('usuarios', {
        'nombre': nombre.trim(),
        'correo': correo.trim().toLowerCase(),
        'remote_id': remoteId,
        'consentimiento': consentimiento ? 1 : 0,
        'creado': DateTime.now().toIso8601String(),
        'updated_at': ahoraUtc(),
        if (conPassword) 'password': '',
      });
      await _crearFilasPorDefecto(txn, id, nuevas: filasNuevas);
      return id;
    });
    return (await obtenerUsuario(id))!;
  }

  Future<void> _crearFilasPorDefecto(DatabaseExecutor ex, int usuarioId,
      {required bool nuevas}) async {
    final pulsera = Pulsera(usuarioId: usuarioId).toMap();
    final pref = Preferencias.porDefecto(usuarioId).toMap();
    if (nuevas) {
      await _insertar('pulsera', pulsera, ex: ex);
      await _insertar('preferencias', pref, ex: ex);
    } else {
      await _insertar('pulsera', {...pulsera, 'updated_at': fechaAntigua},
          ex: ex, encolar: false);
      await _insertar('preferencias', {...pref, 'updated_at': fechaAntigua},
          ex: ex, encolar: false);
    }
  }

  Future<Usuario?> obtenerUsuario(int id) async {
    final d = await db;
    final r = await d.query('usuarios', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : Usuario.fromMap(r.first);
  }

  Future<Usuario?> usuarioPorRemoteId(String remoteId) async {
    final d = await db;
    final r = await d.query('usuarios',
        where: 'remote_id = ?', whereArgs: [remoteId], limit: 1);
    return r.isEmpty ? null : Usuario.fromMap(r.first);
  }

  Future<Usuario?> usuarioPorCorreo(String correo) async {
    final d = await db;
    final r = await d.query('usuarios',
        where: 'correo = ?', whereArgs: [correo.trim().toLowerCase()], limit: 1);
    return r.isEmpty ? null : Usuario.fromMap(r.first);
  }

  Future<List<Usuario>> listarUsuarios() async {
    final d = await db;
    return (await d.query('usuarios', orderBy: 'nombre')).map(Usuario.fromMap).toList();
  }

  /// UPDATE del perfil. Si la cuenta está en Supabase, se encola para
  /// actualizar la tabla `perfiles`.
  Future<int> actualizarUsuario(Usuario u, {bool encolar = true}) async {
    final d = await db;
    final datos = u.toMap()..['updated_at'] = ahoraUtc();
    final n = await d.update('usuarios', datos, where: 'id = ?', whereArgs: [u.id]);
    if (encolar && u.remoteId != null) {
      await _encolar(d, 'usuarios', u.remoteId!, 'UPSERT', datos, u.id!);
    }
    return n;
  }

  /// DELETE: por ON DELETE CASCADE se borran registros, sesiones, pulsera,
  /// preferencias, diario, favoritos, agenda, notificaciones y su cola.
  Future<int> eliminarUsuario(int id) async {
    final d = await db;
    return d.delete('usuarios', where: 'id = ?', whereArgs: [id]);
  }

  // ======================================================== REGISTROS ESTRÉS

  Future<int> insertarRegistro(RegistroEstres r) => _insertar('registros_estres', r.toMap());

  Future<RegistroEstres?> obtenerRegistro(int id) async {
    final d = await db;
    final r = await d.query('registros_estres', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : RegistroEstres.fromMap(r.first);
  }

  Future<RegistroEstres?> ultimoRegistro(int usuarioId) async {
    final d = await db;
    final r = await d.query('registros_estres',
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
        orderBy: 'fecha DESC, id DESC',
        limit: 1);
    return r.isEmpty ? null : RegistroEstres.fromMap(r.first);
  }

  Future<List<RegistroEstres>> listarRegistros(int usuarioId,
      {DateTime? desde, DateTime? hasta}) async {
    final d = await db;
    final where = ['usuario_id = ?'];
    final args = <Object?>[usuarioId];
    if (desde != null) {
      where.add('fecha >= ?');
      args.add(desde.toIso8601String());
    }
    if (hasta != null) {
      where.add('fecha < ?');
      args.add(hasta.toIso8601String());
    }
    final r = await d.query('registros_estres',
        where: where.join(' AND '), whereArgs: args, orderBy: 'fecha DESC, id DESC');
    return r.map(RegistroEstres.fromMap).toList();
  }

  Future<int> actualizarRegistro(RegistroEstres r) =>
      _actualizar('registros_estres', r.toMap(), 'id = ?', [r.id]);

  Future<int> eliminarRegistro(int id) => _eliminar('registros_estres', 'id = ?', [id]);

  /// Promedio del nivel en un rango (AVG).
  Future<double?> promedioNivel(int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT AVG(nivel) AS prom FROM registros_estres
      WHERE usuario_id = ? AND fecha >= ? AND fecha < ?
    ''', [usuarioId, desde.toIso8601String(), hasta.toIso8601String()]);
    return (r.first['prom'] as num?)?.toDouble();
  }

  /// Promedio por día (GROUP BY) para los gráficos.
  Future<Map<String, double>> promedioPorDia(
      int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT substr(fecha, 1, 10) AS dia, AVG(nivel) AS prom
      FROM registros_estres
      WHERE usuario_id = ? AND fecha >= ? AND fecha < ?
      GROUP BY dia ORDER BY dia
    ''', [usuarioId, desde.toIso8601String(), hasta.toIso8601String()]);
    return {for (final f in r) f['dia'] as String: (f['prom'] as num).toDouble()};
  }

  /// Promedio por mes (GROUP BY) para la vista anual.
  Future<Map<String, double>> promedioPorMes(
      int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT substr(fecha, 1, 7) AS mes, AVG(nivel) AS prom
      FROM registros_estres
      WHERE usuario_id = ? AND fecha >= ? AND fecha < ?
      GROUP BY mes ORDER BY mes
    ''', [usuarioId, desde.toIso8601String(), hasta.toIso8601String()]);
    return {for (final f in r) f['mes'] as String: (f['prom'] as num).toDouble()};
  }

  /// Cantidad de mediciones por estado (GROUP BY estado).
  Future<Map<String, int>> conteoPorEstado(
      int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT estado, COUNT(*) AS n FROM registros_estres
      WHERE usuario_id = ? AND fecha >= ? AND fecha < ?
      GROUP BY estado
    ''', [usuarioId, desde.toIso8601String(), hasta.toIso8601String()]);
    return {for (final f in r) f['estado'] as String: (f['n'] as int)};
  }

  // ================================================================ SESIONES

  Future<int> insertarSesion(SesionBienestar s) => _insertar('sesiones', s.toMap());

  Future<SesionBienestar?> obtenerSesion(int id) async {
    final d = await db;
    final r = await d.query('sesiones', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : SesionBienestar.fromMap(r.first);
  }

  Future<List<SesionBienestar>> listarSesiones(int usuarioId,
      {DateTime? desde, DateTime? hasta}) async {
    final d = await db;
    final where = ['usuario_id = ?'];
    final args = <Object?>[usuarioId];
    if (desde != null) {
      where.add('fecha >= ?');
      args.add(desde.toIso8601String());
    }
    if (hasta != null) {
      where.add('fecha < ?');
      args.add(hasta.toIso8601String());
    }
    final r = await d.query('sesiones',
        where: where.join(' AND '), whereArgs: args, orderBy: 'fecha DESC, id DESC');
    return r.map(SesionBienestar.fromMap).toList();
  }

  Future<int> actualizarSesion(int id, Map<String, Object?> cambios) =>
      _actualizar('sesiones', cambios, 'id = ?', [id]);

  Future<int> eliminarSesion(int id) => _eliminar('sesiones', 'id = ?', [id]);

  /// COUNT de sesiones en un rango.
  Future<int> contarSesiones(int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT COUNT(*) AS n FROM sesiones
      WHERE usuario_id = ? AND fecha >= ? AND fecha < ?
    ''', [usuarioId, desde.toIso8601String(), hasta.toIso8601String()]);
    return (r.first['n'] as int?) ?? 0;
  }

  /// Estadísticas de sesiones por tipo: cantidad, minutos y ánimo antes/después.
  Future<List<Map<String, Object?>>> estadisticasSesiones(
      int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    return d.rawQuery('''
      SELECT tipo,
             COUNT(*)                AS n,
             SUM(duracion_seg) / 60  AS minutos,
             AVG(animo_antes)        AS antes,
             AVG(animo_despues)      AS despues
      FROM sesiones
      WHERE usuario_id = ? AND fecha >= ? AND fecha < ?
      GROUP BY tipo ORDER BY n DESC
    ''', [usuarioId, desde.toIso8601String(), hasta.toIso8601String()]);
  }

  // ================================================================= PULSERA

  Future<Pulsera> obtenerPulsera(int usuarioId) async {
    final d = await db;
    final r = await d.query('pulsera',
        where: 'usuario_id = ?', whereArgs: [usuarioId], limit: 1);
    if (r.isNotEmpty) return Pulsera.fromMap(r.first);
    await _insertar('pulsera', Pulsera(usuarioId: usuarioId).toMap());
    return obtenerPulsera(usuarioId);
  }

  Future<int> actualizarPulsera(Pulsera p) =>
      _actualizar('pulsera', p.toMap(), 'usuario_id = ?', [p.usuarioId]);

  /// "Olvidar dispositivo": vuelve a los valores por defecto.
  Future<int> restablecerPulsera(int usuarioId) => _actualizar(
      'pulsera', Pulsera(usuarioId: usuarioId).toMap(), 'usuario_id = ?', [usuarioId]);

  Future<int> eliminarPulsera(int usuarioId) =>
      _eliminar('pulsera', 'usuario_id = ?', [usuarioId]);

  // ============================================================ PREFERENCIAS

  Future<Preferencias> obtenerPreferencias(int usuarioId) async {
    final d = await db;
    final r = await d.query('preferencias',
        where: 'usuario_id = ?', whereArgs: [usuarioId], limit: 1);
    if (r.isNotEmpty) return Preferencias.fromMap(r.first);
    final p = Preferencias.porDefecto(usuarioId);
    await _insertar('preferencias', p.toMap());
    return p;
  }

  Future<int> actualizarPreferencias(Preferencias p) =>
      _actualizar('preferencias', p.toMap(), 'usuario_id = ?', [p.usuarioId]);

  Future<int> eliminarPreferencias(int usuarioId) =>
      _eliminar('preferencias', 'usuario_id = ?', [usuarioId]);

  // ======================================================= DIARIO EMOCIONAL

  Future<int> insertarDiario(EntradaDiario e) => _insertar('diario_emocional', e.toMap());

  Future<EntradaDiario?> obtenerDiario(int id) async {
    final d = await db;
    final r = await d.query('diario_emocional', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : EntradaDiario.fromMap(r.first);
  }

  Future<List<EntradaDiario>> listarDiario(int usuarioId, {String? emocion}) async {
    final d = await db;
    final r = await d.query('diario_emocional',
        where: emocion == null ? 'usuario_id = ?' : 'usuario_id = ? AND emocion = ?',
        whereArgs: emocion == null ? [usuarioId] : [usuarioId, emocion],
        orderBy: 'fecha DESC, id DESC');
    return r.map(EntradaDiario.fromMap).toList();
  }

  Future<int> actualizarDiario(EntradaDiario e) =>
      _actualizar('diario_emocional', e.toMap(), 'id = ?', [e.id]);

  Future<int> eliminarDiario(int id) => _eliminar('diario_emocional', 'id = ?', [id]);

  /// Emociones más frecuentes (GROUP BY emocion).
  Future<Map<String, int>> conteoEmociones(
      int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT emocion, COUNT(*) AS n FROM diario_emocional
      WHERE usuario_id = ? AND fecha >= ? AND fecha < ?
      GROUP BY emocion ORDER BY n DESC
    ''', [usuarioId, desde.toIso8601String(), hasta.toIso8601String()]);
    return {for (final f in r) f['emocion'] as String: f['n'] as int};
  }

  // ============================================================== FAVORITOS

  Future<int> insertarFavorito(Favorito f) =>
      _insertar('favoritos', f.toMap(), conflicto: ConflictAlgorithm.ignore);

  Future<List<Favorito>> listarFavoritos(int usuarioId, {String? tipo}) async {
    final d = await db;
    final r = await d.query('favoritos',
        where: tipo == null ? 'usuario_id = ?' : 'usuario_id = ? AND tipo_recurso = ?',
        whereArgs: tipo == null ? [usuarioId] : [usuarioId, tipo],
        orderBy: 'fecha DESC, id DESC');
    return r.map(Favorito.fromMap).toList();
  }

  /// Ids de los recursos marcados como favoritos (para pintar los corazones).
  Future<Set<String>> idsFavoritos(int usuarioId, String tipo) async {
    final d = await db;
    final r = await d.query('favoritos',
        columns: ['recurso_id'],
        where: 'usuario_id = ? AND tipo_recurso = ?',
        whereArgs: [usuarioId, tipo]);
    return {for (final f in r) f['recurso_id'] as String};
  }

  Future<int> eliminarFavorito(int id) => _eliminar('favoritos', 'id = ?', [id]);

  Future<int> eliminarFavoritoRecurso(int usuarioId, String tipo, String recursoId) =>
      _eliminar('favoritos', 'usuario_id = ? AND tipo_recurso = ? AND recurso_id = ?',
          [usuarioId, tipo, recursoId]);

  // ================================================================= AGENDA

  Future<int> insertarActividad(ActividadAgenda a) =>
      _insertar('agenda_academica', a.toMap());

  Future<ActividadAgenda?> obtenerActividad(int id) async {
    final d = await db;
    final r = await d.query('agenda_academica', where: 'id = ?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : ActividadAgenda.fromMap(r.first);
  }

  Future<List<ActividadAgenda>> listarActividades(int usuarioId,
      {DateTime? desde, DateTime? hasta, String? tipo, bool? completado}) async {
    final d = await db;
    final where = ['usuario_id = ?'];
    final args = <Object?>[usuarioId];
    if (desde != null) {
      where.add('fecha_evento >= ?');
      args.add(fechaSql(desde));
    }
    if (hasta != null) {
      where.add('fecha_evento < ?');
      args.add(fechaSql(hasta));
    }
    if (tipo != null) {
      where.add('tipo = ?');
      args.add(tipo);
    }
    if (completado != null) {
      where.add('completado = ?');
      args.add(completado ? 1 : 0);
    }
    final r = await d.query('agenda_academica',
        where: where.join(' AND '),
        whereArgs: args,
        orderBy: "fecha_evento ASC, CASE WHEN hora IS NULL OR hora = '' THEN '99' ELSE hora END ASC");
    return r.map(ActividadAgenda.fromMap).toList();
  }

  /// Próximas actividades pendientes (desde hoy).
  Future<List<ActividadAgenda>> proximasActividades(int usuarioId, {int limite = 3}) async {
    final hoy = DateTime.now();
    final lista = await listarActividades(usuarioId,
        desde: DateTime(hoy.year, hoy.month, hoy.day), completado: false);
    return lista.take(limite).toList();
  }

  Future<int> actualizarActividad(ActividadAgenda a) =>
      _actualizar('agenda_academica', a.toMap(), 'id = ?', [a.id]);

  Future<int> eliminarActividad(int id) => _eliminar('agenda_academica', 'id = ?', [id]);

  Future<({int total, int hechas})> resumenAgenda(
      int usuarioId, DateTime desde, DateTime hasta) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT COUNT(*) AS total, COALESCE(SUM(completado), 0) AS hechas
      FROM agenda_academica
      WHERE usuario_id = ? AND fecha_evento >= ? AND fecha_evento < ?
    ''', [usuarioId, fechaSql(desde), fechaSql(hasta)]);
    return (total: (r.first['total'] as int?) ?? 0, hechas: (r.first['hechas'] as int?) ?? 0);
  }

  // ========================================================= NOTIFICACIONES

  Future<int> insertarNotificacion(Notificacion n) => _insertar('notificaciones', n.toMap());

  Future<List<Notificacion>> listarNotificaciones(int usuarioId, {int limite = 100}) async {
    final d = await db;
    final r = await d.query('notificaciones',
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
        orderBy: 'fecha DESC, id DESC',
        limit: limite);
    return r.map(Notificacion.fromMap).toList();
  }

  Future<int> contarNoLeidas(int usuarioId) async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) AS n FROM notificaciones WHERE usuario_id = ? AND leida = 0',
        [usuarioId]);
    return (r.first['n'] as int?) ?? 0;
  }

  Future<bool> existeNotificacion(int usuarioId, String referencia) async {
    final d = await db;
    final r = await d.query('notificaciones',
        columns: ['id'],
        where: 'usuario_id = ? AND referencia = ?',
        whereArgs: [usuarioId, referencia],
        limit: 1);
    return r.isNotEmpty;
  }

  Future<int> marcarLeida(int id) =>
      _actualizar('notificaciones', {'leida': 1}, 'id = ?', [id]);

  Future<int> marcarTodasLeidas(int usuarioId) => _actualizar(
      'notificaciones', {'leida': 1}, 'usuario_id = ? AND leida = 0', [usuarioId]);

  Future<int> eliminarNotificacion(int id) => _eliminar('notificaciones', 'id = ?', [id]);

  // ================================================================= FRASES

  Future<void> guardarFrases(List<Frase> frases) async {
    final d = await db;
    final b = d.batch();
    for (final f in frases) {
      b.insert('frases', f.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await b.commit(noResult: true);
  }

  Future<List<Frase>> listarFrases({int limite = 15, int offset = 0}) async {
    final d = await db;
    final r = await d.query('frases', orderBy: 'id', limit: limite, offset: offset);
    return r.map(Frase.fromMap).toList();
  }

  Future<Frase?> fraseAleatoria() async {
    final d = await db;
    final r = await d.rawQuery('SELECT * FROM frases ORDER BY RANDOM() LIMIT 1');
    return r.isEmpty ? null : Frase.fromMap(r.first);
  }

  Future<int> contarFrases() async {
    final d = await db;
    final r = await d.rawQuery('SELECT COUNT(*) AS n FROM frases');
    return (r.first['n'] as int?) ?? 0;
  }

  // ============================================================ CACHÉ DE API

  /// Devuelve el contenido guardado si tiene menos de [maxEdad].
  Future<String?> leerCache(String clave, {Duration? maxEdad}) async {
    final d = await db;
    final r = await d.query('cache_api', where: 'clave = ?', whereArgs: [clave], limit: 1);
    if (r.isEmpty) return null;
    final fecha = DateTime.tryParse(r.first['fecha'] as String);
    if (maxEdad != null && (fecha == null || DateTime.now().difference(fecha) > maxEdad)) {
      return null;
    }
    return r.first['contenido'] as String;
  }

  Future<void> guardarCache(String clave, String contenido) async {
    final d = await db;
    await d.insert('cache_api',
        {'clave': clave, 'contenido': contenido, 'fecha': DateTime.now().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ======================================================== SINCRONIZACIÓN

  /// Operaciones pendientes del usuario (en orden de llegada).
  Future<List<Map<String, Object?>>> operacionesPendientes(int usuarioId,
      {int maxIntentos = 8}) async {
    final d = await db;
    return d.query('cola_sincronizacion',
        where: 'usuario_id = ? AND intentos < ?',
        whereArgs: [usuarioId, maxIntentos],
        orderBy: 'id');
  }

  Future<int> contarPendientes(int usuarioId) async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) AS n FROM cola_sincronizacion WHERE usuario_id = ?', [usuarioId]);
    return (r.first['n'] as int?) ?? 0;
  }

  Future<int> contarConError(int usuarioId) async {
    final d = await db;
    final r = await d.rawQuery(
        "SELECT COUNT(*) AS n FROM cola_sincronizacion WHERE usuario_id = ? AND estado = 'error'",
        [usuarioId]);
    return (r.first['n'] as int?) ?? 0;
  }

  /// Borra de la cola las operaciones ya subidas.
  Future<void> completarOperaciones(List<int> ids) async {
    if (ids.isEmpty) return;
    final d = await db;
    await d.delete('cola_sincronizacion',
        where: 'id IN (${List.filled(ids.length, '?').join(',')})', whereArgs: ids);
  }

  Future<void> fallarOperaciones(List<int> ids, String error) async {
    if (ids.isEmpty) return;
    final d = await db;
    await d.rawUpdate('''
      UPDATE cola_sincronizacion
      SET intentos = intentos + 1, estado = 'error', ultimo_error = ?
      WHERE id IN (${List.filled(ids.length, '?').join(',')})
    ''', [error, ...ids]);
  }

  /// Vuelve a intentar las operaciones con error (botón "Reintentar").
  Future<void> reiniciarErrores(int usuarioId) async {
    final d = await db;
    await d.update('cola_sincronizacion', {'intentos': 0, 'estado': 'pendiente'},
        where: 'usuario_id = ?', whereArgs: [usuarioId]);
  }

  /// Descarta operaciones de un registro (cuando gana la versión de la nube).
  Future<void> descartarOperaciones(int usuarioId, String tabla, String uuid) async {
    final d = await db;
    await d.delete('cola_sincronizacion',
        where: 'usuario_id = ? AND tabla = ? AND registro_uuid = ?',
        whereArgs: [usuarioId, tabla, uuid]);
  }

  /// Marca la fila como sincronizada si ya no le quedan operaciones.
  Future<void> marcarSincronizado(String tabla, String uuid) async {
    if (tabla == 'usuarios') return;
    final d = await db;
    await d.rawUpdate('''
      UPDATE $tabla SET sync_status = 'sincronizado'
      WHERE uuid = ? AND NOT EXISTS (
        SELECT 1 FROM cola_sincronizacion WHERE tabla = ? AND registro_uuid = ?)
    ''', [uuid, tabla, uuid]);
  }

  Future<Map<String, Object?>?> filaPorUuid(String tabla, String uuid) async {
    final d = await db;
    final r = await d.query(tabla, where: 'uuid = ?', whereArgs: [uuid], limit: 1);
    return r.isEmpty ? null : r.first;
  }

  Future<Map<String, Object?>?> filaPorUsuario(String tabla, int usuarioId) async {
    final d = await db;
    final r = await d.query(tabla, where: 'usuario_id = ?', whereArgs: [usuarioId], limit: 1);
    return r.isEmpty ? null : r.first;
  }

  /// Guarda en SQLite una fila que vino de Supabase (sin volver a encolarla).
  Future<void> aplicarRemoto(String tabla, Map<String, Object?> datos) async {
    final d = await db;
    final usuarioId = datos['usuario_id'] as int;
    int n;
    if (tablasUnoAUno.contains(tabla)) {
      n = await d.update(tabla, datos, where: 'usuario_id = ?', whereArgs: [usuarioId]);
    } else {
      n = await d.update(tabla, datos, where: 'uuid = ?', whereArgs: [datos['uuid']]);
    }
    if (n == 0) {
      await d.insert(tabla, datos, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  /// Borra en SQLite una fila eliminada en otro dispositivo.
  Future<void> eliminarRemoto(String tabla, String uuid) async {
    final d = await db;
    await d.delete(tabla, where: 'uuid = ?', whereArgs: [uuid]);
  }

  /// Filas pendientes que no tienen operación en la cola (por ejemplo, datos
  /// creados antes de la versión 2) → se encolan para subirlas.
  Future<int> encolarHuerfanos(int usuarioId) async {
    final d = await db;
    var total = 0;
    for (final t in tablasSync) {
      final filas = await d.rawQuery('''
        SELECT * FROM $t
        WHERE usuario_id = ? AND sync_status = 'pendiente' AND uuid IS NOT NULL
          AND uuid NOT IN (SELECT registro_uuid FROM cola_sincronizacion WHERE tabla = ?)
      ''', [usuarioId, t]);
      for (final f in filas) {
        await _encolar(d, t, f['uuid'] as String, 'UPSERT', f, usuarioId);
        total++;
      }
    }
    return total;
  }

  Future<String?> ultimaDescarga(int usuarioId, String tabla) async {
    final d = await db;
    final r = await d.query('sync_estado',
        where: 'usuario_id = ? AND tabla = ?', whereArgs: [usuarioId, tabla], limit: 1);
    return r.isEmpty ? null : r.first['ultima_descarga'] as String?;
  }

  Future<void> guardarUltimaDescarga(int usuarioId, String tabla, String valor) async {
    final d = await db;
    await d.insert(
        'sync_estado', {'usuario_id': usuarioId, 'tabla': tabla, 'ultima_descarga': valor},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ================================================================ EXPORTAR

  /// Genera un CSV con todos los datos del usuario.
  Future<String> exportarCsv(int usuarioId) async {
    final u = await obtenerUsuario(usuarioId);
    final regs = await listarRegistros(usuarioId);
    final ses = await listarSesiones(usuarioId);
    final p = await obtenerPulsera(usuarioId);
    final pref = await obtenerPreferencias(usuarioId);
    final diario = await listarDiario(usuarioId);
    final agenda = await listarActividades(usuarioId);
    final favs = await listarFavoritos(usuarioId);
    String c(Object? v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';

    final b = StringBuffer()
      ..writeln('# USUARIO')
      ..writeln('nombre,correo,creado')
      ..writeln([c(u?.nombre), c(u?.correo), c(u?.creado)].join(','))
      ..writeln()
      ..writeln('# REGISTROS DE ESTRES (simulados por la pulsera)')
      ..writeln('fecha,nivel,estado,nota');
    for (final r in regs) {
      b.writeln([c(r.fecha.toIso8601String()), r.nivel, c(r.estado), c(r.nota)].join(','));
    }
    b
      ..writeln()
      ..writeln('# SESIONES')
      ..writeln('fecha,tipo,duracion_seg,animo_antes,animo_despues,nivel_antes,nivel_despues,comentario');
    for (final s in ses) {
      b.writeln([
        c(s.fecha.toIso8601String()), c(s.tipo), s.duracionSeg, s.animoAntes,
        s.animoDespues ?? '', c(s.nivelAntes), c(s.nivelDespues), c(s.comentario)
      ].join(','));
    }
    b
      ..writeln()
      ..writeln('# DIARIO EMOCIONAL')
      ..writeln('fecha,emocion,intensidad,motivo,descripcion');
    for (final e in diario) {
      b.writeln([c(e.fecha.toIso8601String()), c(e.emocion), e.intensidad, c(e.motivo),
        c(e.descripcion)].join(','));
    }
    b
      ..writeln()
      ..writeln('# AGENDA ACADEMICA')
      ..writeln('fecha,hora,tipo,titulo,prioridad,completado');
    for (final a in agenda) {
      b.writeln([c(fechaSql(a.fechaEvento)), c(a.hora), c(a.tipo), c(a.titulo),
        c(a.prioridad), a.completado ? 1 : 0].join(','));
    }
    b
      ..writeln()
      ..writeln('# FAVORITOS')
      ..writeln('tipo,titulo,subtitulo');
    for (final f in favs) {
      b.writeln([c(f.tipoRecurso), c(f.titulo), c(f.subtitulo)].join(','));
    }
    b
      ..writeln()
      ..writeln('# PULSERA (simulada)')
      ..writeln('nombre,conectada,bateria,intensidad,ritmo,umbral_alerta')
      ..writeln([c(p.nombre), p.conectada ? 1 : 0, p.bateria, p.intensidad, c(p.ritmo),
        p.umbralAlerta].join(','))
      ..writeln()
      ..writeln('# PREFERENCIAS')
      ..writeln(Preferencias.claves.join(','))
      ..writeln(Preferencias.claves.map((k) => pref[k] ? 1 : 0).join(','));
    return b.toString();
  }

  // ===================================================== DATOS DE EJEMPLO

  /// Genera 35 días de mediciones y sesiones SIMULADAS para el usuario
  /// actual (para ver los gráficos). Se suben a la nube como cualquier dato.
  Future<void> generarDatosEjemplo(int usuarioId) async {
    final d = await db;
    final rnd = Random();
    final ahora = DateTime.now();
    await d.transaction((txn) async {
      for (var dia = 34; dia >= 0; dia--) {
        final base = 30 + dia * 0.9;
        for (final h in [8, 11, 14, 17, 20]) {
          final f = DateTime(ahora.year, ahora.month, ahora.day - dia, h, rnd.nextInt(50));
          if (f.isAfter(ahora)) continue;
          var nivel = (base + rnd.nextInt(26) - 8 + (h == 14 || h == 17 ? 10 : 0)).round();
          nivel = nivel.clamp(8, 92);
          await _insertar('registros_estres',
              RegistroEstres.nuevo(usuarioId, nivel, fecha: f, nota: 'Dato simulado').toMap(),
              ex: txn);
        }
        if (dia % 2 == 0) {
          const tipos = ['Respiración', 'Música', 'Vibración', 'Video'];
          final antes = 2 + rnd.nextInt(2);
          await _insertar(
              'sesiones',
              SesionBienestar(
                usuarioId: usuarioId,
                tipo: tipos[(dia ~/ 2) % 4],
                duracionSeg: [240, 300, 600][rnd.nextInt(3)],
                animoAntes: antes,
                animoDespues: (antes + rnd.nextInt(3) - 1).clamp(1, 5),
                comentario: 'Dato simulado',
                nivelAntes: rnd.nextBool() ? 'Moderado' : 'Alto',
                nivelDespues: rnd.nextBool() ? 'Tranquilo' : 'Moderado',
                fecha: DateTime(ahora.year, ahora.month, ahora.day - dia, 18, 30),
              ).toMap(),
              ex: txn);
        }
      }
    });
  }
}
