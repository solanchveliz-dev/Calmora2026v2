/// Modelos de Calmora. Cada uno se convierte a/desde Map para sqflite.
/// Los modelos nuevos (diario, agenda, favoritos...) están en bienestar.dart.
library;

class Usuario {
  final int? id;
  final String nombre;
  final String correo;

  /// UUID del usuario en Supabase Auth (null = cuenta local de invitado).
  /// La contraseña ya NO se guarda en SQLite: la gestiona Supabase Auth.
  final String? remoteId;
  final String? foto;
  final bool consentimiento;
  final String creado;

  const Usuario({
    this.id,
    required this.nombre,
    required this.correo,
    this.remoteId,
    this.foto,
    this.consentimiento = false,
    required this.creado,
  });

  factory Usuario.fromMap(Map<String, Object?> m) => Usuario(
        id: m['id'] as int?,
        nombre: m['nombre'] as String,
        correo: m['correo'] as String,
        remoteId: m['remote_id'] as String?,
        foto: m['foto'] as String?,
        consentimiento: (m['consentimiento'] as int? ?? 0) == 1,
        creado: m['creado'] as String,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'nombre': nombre,
        'correo': correo,
        'remote_id': remoteId,
        'foto': foto,
        'consentimiento': consentimiento ? 1 : 0,
        'creado': creado,
      };

  Usuario copyWith(
          {String? nombre, String? correo, String? remoteId, bool? consentimiento}) =>
      Usuario(
        id: id,
        nombre: nombre ?? this.nombre,
        correo: correo ?? this.correo,
        remoteId: remoteId ?? this.remoteId,
        foto: foto,
        consentimiento: consentimiento ?? this.consentimiento,
        creado: creado,
      );

  bool get esInvitado => remoteId == null;
  String get inicial => nombre.trim().isEmpty ? '?' : nombre.trim()[0].toUpperCase();
  String get primerNombre => nombre.trim().split(RegExp(r'\s+')).first;
}

/// Estado según el nivel: Tranquilo < 35, Moderado < 65, Alto ≥ 65.
String estadoDeNivel(int nivel) =>
    nivel < 35 ? 'Tranquilo' : (nivel < 65 ? 'Moderado' : 'Alto');

class RegistroEstres {
  final int? id;
  final int usuarioId;
  final int nivel;
  final String estado;
  final String nota;
  final DateTime fecha;

  const RegistroEstres({
    this.id,
    required this.usuarioId,
    required this.nivel,
    required this.estado,
    this.nota = '',
    required this.fecha,
  });

  factory RegistroEstres.nuevo(int usuarioId, int nivel, {String nota = '', DateTime? fecha}) =>
      RegistroEstres(
        usuarioId: usuarioId,
        nivel: nivel,
        estado: estadoDeNivel(nivel),
        nota: nota,
        fecha: fecha ?? DateTime.now(),
      );

  factory RegistroEstres.fromMap(Map<String, Object?> m) => RegistroEstres(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        nivel: m['nivel'] as int,
        estado: m['estado'] as String,
        nota: (m['nota'] as String?) ?? '',
        fecha: DateTime.parse(m['fecha'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'nivel': nivel,
        'estado': estado,
        'nota': nota,
        'fecha': fecha.toIso8601String(),
      };
}

/// Una sesión de bienestar (respiración, música, vibración o video).
class SesionBienestar {
  final int? id;
  final int usuarioId;
  final String tipo;
  final int duracionSeg;
  final int animoAntes;
  final int? animoDespues;
  final String comentario;
  final String nivelAntes;
  final String? nivelDespues;
  final DateTime fecha;

  const SesionBienestar({
    this.id,
    required this.usuarioId,
    required this.tipo,
    this.duracionSeg = 0,
    required this.animoAntes,
    this.animoDespues,
    this.comentario = '',
    required this.nivelAntes,
    this.nivelDespues,
    required this.fecha,
  });

  factory SesionBienestar.fromMap(Map<String, Object?> m) => SesionBienestar(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        tipo: m['tipo'] as String,
        duracionSeg: (m['duracion_seg'] as int?) ?? 0,
        animoAntes: (m['animo_antes'] as int?) ?? 3,
        animoDespues: m['animo_despues'] as int?,
        comentario: (m['comentario'] as String?) ?? '',
        nivelAntes: (m['nivel_antes'] as String?) ?? 'Moderado',
        nivelDespues: m['nivel_despues'] as String?,
        fecha: DateTime.parse(m['fecha'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'tipo': tipo,
        'duracion_seg': duracionSeg,
        'animo_antes': animoAntes,
        'animo_despues': animoDespues,
        'comentario': comentario,
        'nivel_antes': nivelAntes,
        'nivel_despues': nivelDespues,
        'fecha': fecha.toIso8601String(),
      };

  String get duracionTexto {
    final m = duracionSeg ~/ 60;
    return m >= 1 ? '$m min' : '$duracionSeg s';
  }
}

class Pulsera {
  final int? id;
  final int usuarioId;
  final String nombre;
  final bool conectada;
  final int bateria;
  final int intensidad;
  final String ritmo;
  final DateTime? ultimaSync;

  /// Nivel (simulado) a partir del cual se muestra la alerta de estrés alto.
  final int umbralAlerta;

  /// Si la pulsera (simulada) vibra cuando se detecta estrés alto.
  final bool alertaVibracion;

  const Pulsera({
    this.id,
    required this.usuarioId,
    this.nombre = 'Calmora Band',
    this.conectada = false,
    this.bateria = 0,
    this.intensidad = 70,
    this.ritmo = 'Suave',
    this.ultimaSync,
    this.umbralAlerta = 65,
    this.alertaVibracion = true,
  });

  factory Pulsera.fromMap(Map<String, Object?> m) => Pulsera(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        nombre: (m['nombre'] as String?) ?? 'Calmora Band',
        conectada: (m['conectada'] as int? ?? 0) == 1,
        bateria: (m['bateria'] as int?) ?? 0,
        intensidad: (m['intensidad'] as int?) ?? 70,
        ritmo: (m['ritmo'] as String?) ?? 'Suave',
        ultimaSync: m['ultima_sync'] == null
            ? null
            : DateTime.parse(m['ultima_sync'] as String),
        umbralAlerta: (m['umbral_alerta'] as int?) ?? 65,
        alertaVibracion: (m['alerta_vibracion'] as int? ?? 1) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'nombre': nombre,
        'conectada': conectada ? 1 : 0,
        'bateria': bateria,
        'intensidad': intensidad,
        'ritmo': ritmo,
        'ultima_sync': ultimaSync?.toIso8601String(),
        'umbral_alerta': umbralAlerta,
        'alerta_vibracion': alertaVibracion ? 1 : 0,
      };

  Pulsera copyWith({
    bool? conectada,
    int? bateria,
    int? intensidad,
    String? ritmo,
    DateTime? ultimaSync,
    bool borrarSync = false,
    int? umbralAlerta,
    bool? alertaVibracion,
  }) =>
      Pulsera(
        id: id,
        usuarioId: usuarioId,
        nombre: nombre,
        conectada: conectada ?? this.conectada,
        bateria: bateria ?? this.bateria,
        intensidad: intensidad ?? this.intensidad,
        ritmo: ritmo ?? this.ritmo,
        ultimaSync: borrarSync ? null : (ultimaSync ?? this.ultimaSync),
        umbralAlerta: umbralAlerta ?? this.umbralAlerta,
        alertaVibracion: alertaVibracion ?? this.alertaVibracion,
      );
}

/// Preferencias, notificaciones y permisos del usuario (una fila por usuario).
class Preferencias {
  final int usuarioId;
  final Map<String, bool> valores;

  static const claves = [
    'musica', 'respiracion', 'videos', 'vibracion',
    'notif_general', 'notif_alertas', 'notif_recordatorios',
    'notif_consejos', 'notif_novedades',
    'perm_bluetooth', 'perm_notificaciones', 'perm_actividad',
  ];

  const Preferencias(this.usuarioId, this.valores);

  factory Preferencias.porDefecto(int usuarioId) => Preferencias(usuarioId, {
        for (final k in claves) k: k != 'notif_novedades',
      });

  factory Preferencias.fromMap(Map<String, Object?> m) => Preferencias(
        m['usuario_id'] as int,
        {for (final k in claves) k: (m[k] as int? ?? 0) == 1},
      );

  Map<String, Object?> toMap() => {
        'usuario_id': usuarioId,
        for (final k in claves) k: (valores[k] ?? false) ? 1 : 0,
      };

  bool operator [](String clave) => valores[clave] ?? false;

  Preferencias con(String clave, bool valor) =>
      Preferencias(usuarioId, {...valores, clave: valor});
}

/// Frase motivacional (viene de la API o del respaldo local).
class Frase {
  final int id;
  final String texto;
  final String autor;
  const Frase({required this.id, required this.texto, required this.autor});

  factory Frase.fromJson(Map<String, dynamic> j) => Frase(
        id: j['id'] as int? ?? 0,
        texto: j['quote'] as String? ?? '',
        autor: j['author'] as String? ?? 'Anónimo',
      );

  factory Frase.fromMap(Map<String, Object?> m) => Frase(
        id: m['id'] as int,
        texto: m['texto'] as String,
        autor: m['autor'] as String,
      );

  Map<String, Object?> toMap() => {'id': id, 'texto': texto, 'autor': autor};
}
