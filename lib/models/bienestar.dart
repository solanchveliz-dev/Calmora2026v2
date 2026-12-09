/// Modelos nuevos de Calmora 2.0: diario emocional, favoritos, agenda
/// académica, notificaciones y el contenido que llega de las APIs.
library;

import '../utils/texto.dart';

// ============================================================ DIARIO

const emociones = [
  'Feliz', 'Tranquilo', 'Motivado', 'Cansado',
  'Ansioso', 'Estresado', 'Triste', 'Enojado',
];
const emojisEmocion = {
  'Feliz': '😊', 'Tranquilo': '😌', 'Motivado': '💪', 'Cansado': '🥱',
  'Ansioso': '😟', 'Estresado': '😣', 'Triste': '😢', 'Enojado': '😠',
};
const motivosDiario = [
  'Exámenes', 'Tareas', 'Exposición', 'Familia',
  'Amigos', 'Salud', 'Sueño', 'Otro',
];

class EntradaDiario {
  final int? id;
  final int usuarioId;
  final String emocion;
  final int intensidad; // 1..5
  final String motivo;
  final String descripcion;
  final DateTime fecha;

  const EntradaDiario({
    this.id,
    required this.usuarioId,
    required this.emocion,
    required this.intensidad,
    this.motivo = '',
    this.descripcion = '',
    required this.fecha,
  });

  factory EntradaDiario.fromMap(Map<String, Object?> m) => EntradaDiario(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        emocion: m['emocion'] as String,
        intensidad: (m['intensidad'] as int?) ?? 3,
        motivo: (m['motivo'] as String?) ?? '',
        descripcion: (m['descripcion'] as String?) ?? '',
        fecha: DateTime.parse(m['fecha'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'emocion': emocion,
        'intensidad': intensidad,
        'motivo': motivo,
        'descripcion': descripcion,
        'fecha': fecha.toIso8601String(),
      };

  String get emoji => emojisEmocion[emocion] ?? '🙂';
}

// ========================================================= FAVORITOS

/// tipo_recurso: 'frase', 'video' o 'musica'.
class Favorito {
  final int? id;
  final int usuarioId;
  final String tipoRecurso;
  final String recursoId;
  final String titulo;
  final String subtitulo;
  final String? imagenUrl;
  final String? url;
  final DateTime fecha;

  const Favorito({
    this.id,
    required this.usuarioId,
    required this.tipoRecurso,
    required this.recursoId,
    required this.titulo,
    this.subtitulo = '',
    this.imagenUrl,
    this.url,
    required this.fecha,
  });

  factory Favorito.fromMap(Map<String, Object?> m) => Favorito(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        tipoRecurso: m['tipo_recurso'] as String,
        recursoId: m['recurso_id'] as String,
        titulo: m['titulo'] as String,
        subtitulo: (m['subtitulo'] as String?) ?? '',
        imagenUrl: m['imagen_url'] as String?,
        url: m['url'] as String?,
        fecha: DateTime.parse(m['fecha'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'tipo_recurso': tipoRecurso,
        'recurso_id': recursoId,
        'titulo': titulo,
        'subtitulo': subtitulo,
        'imagen_url': imagenUrl,
        'url': url,
        'fecha': fecha.toIso8601String(),
      };
}

// ============================================================ AGENDA

const tiposActividad = [
  'Examen', 'Tarea', 'Exposición', 'Entrega de proyecto',
  'Horario de estudio', 'Pausa de descanso',
];
const prioridades = ['Alta', 'Media', 'Baja'];

class ActividadAgenda {
  final int? id;
  final int usuarioId;
  final String titulo;
  final String descripcion;
  final String tipo;
  final DateTime fechaEvento; // solo la fecha
  final String hora; // HH:mm ('' = todo el día)
  final String prioridad;
  final bool completado;

  const ActividadAgenda({
    this.id,
    required this.usuarioId,
    required this.titulo,
    this.descripcion = '',
    required this.tipo,
    required this.fechaEvento,
    this.hora = '',
    this.prioridad = 'Media',
    this.completado = false,
  });

  factory ActividadAgenda.fromMap(Map<String, Object?> m) => ActividadAgenda(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        titulo: m['titulo'] as String,
        descripcion: (m['descripcion'] as String?) ?? '',
        tipo: m['tipo'] as String,
        fechaEvento: DateTime.parse(m['fecha_evento'] as String),
        hora: (m['hora'] as String?) ?? '',
        prioridad: (m['prioridad'] as String?) ?? 'Media',
        completado: (m['completado'] as int? ?? 0) == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'titulo': titulo,
        'descripcion': descripcion,
        'tipo': tipo,
        'fecha_evento': fechaSql(fechaEvento),
        'hora': hora,
        'prioridad': prioridad,
        'completado': completado ? 1 : 0,
      };

  ActividadAgenda copyWith({bool? completado}) => ActividadAgenda(
        id: id,
        usuarioId: usuarioId,
        titulo: titulo,
        descripcion: descripcion,
        tipo: tipo,
        fechaEvento: fechaEvento,
        hora: hora,
        prioridad: prioridad,
        completado: completado ?? this.completado,
      );

  /// Fecha y hora completas del evento (si no tiene hora, a las 08:00).
  DateTime get momento {
    final p = hora.split(':');
    final h = p.length == 2 ? int.tryParse(p[0]) ?? 8 : 8;
    final mi = p.length == 2 ? int.tryParse(p[1]) ?? 0 : 0;
    return DateTime(fechaEvento.year, fechaEvento.month, fechaEvento.day, h, mi);
  }
}

/// 2026-12-08
String fechaSql(DateTime f) =>
    '${f.year}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';

// ===================================================== NOTIFICACIONES

/// tipo: 'alerta', 'recordatorio', 'agenda', 'consejo' o 'sistema'.
class Notificacion {
  final int? id;
  final int usuarioId;
  final String titulo;
  final String mensaje;
  final String tipo;
  final bool leida;
  final String? referencia;
  final DateTime fecha;

  const Notificacion({
    this.id,
    required this.usuarioId,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    this.leida = false,
    this.referencia,
    required this.fecha,
  });

  factory Notificacion.fromMap(Map<String, Object?> m) => Notificacion(
        id: m['id'] as int?,
        usuarioId: m['usuario_id'] as int,
        titulo: m['titulo'] as String,
        mensaje: (m['mensaje'] as String?) ?? '',
        tipo: (m['tipo'] as String?) ?? 'sistema',
        leida: (m['leida'] as int? ?? 0) == 1,
        referencia: m['referencia'] as String?,
        fecha: DateTime.parse(m['fecha'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'titulo': titulo,
        'mensaje': mensaje,
        'tipo': tipo,
        'leida': leida ? 1 : 0,
        'referencia': referencia,
        'fecha': fecha.toIso8601String(),
      };
}

// ====================================================== CONTENIDO API

/// Video de YouTube Data API v3 (search.list + videos.list).
class VideoYouTube {
  final String id;
  final String titulo;
  final String canal;
  final String descripcion;
  final String miniatura;
  final int duracionSeg;
  final DateTime? publicado;

  const VideoYouTube({
    required this.id,
    required this.titulo,
    required this.canal,
    required this.descripcion,
    required this.miniatura,
    this.duracionSeg = 0,
    this.publicado,
  });

  String get url => 'https://www.youtube.com/watch?v=$id';
  String get duracion => duracionSeg == 0 ? '' : duracionTexto(duracionSeg);

  /// Construye el video desde un ítem de search.list (snippet).
  factory VideoYouTube.desdeBusqueda(Map<String, dynamic> j) {
    final sn = (j['snippet'] as Map?)?.cast<String, dynamic>() ?? const {};
    final miniaturas = (sn['thumbnails'] as Map?)?.cast<String, dynamic>() ?? const {};
    String mini = '';
    for (final k in ['high', 'medium', 'default']) {
      final t = miniaturas[k];
      if (t is Map && t['url'] is String) {
        mini = t['url'] as String;
        break;
      }
    }
    final idObj = j['id'];
    final id = idObj is Map ? (idObj['videoId'] as String? ?? '') : (idObj as String? ?? '');
    return VideoYouTube(
      id: id,
      titulo: decodificarHtml(sn['title'] as String? ?? ''),
      canal: decodificarHtml(sn['channelTitle'] as String? ?? ''),
      descripcion: decodificarHtml(sn['description'] as String? ?? ''),
      miniatura: mini,
      publicado: DateTime.tryParse(sn['publishedAt'] as String? ?? ''),
    );
  }

  VideoYouTube conDetalles({int? duracionSeg, String? descripcion}) => VideoYouTube(
        id: id,
        titulo: titulo,
        canal: canal,
        descripcion: descripcion ?? this.descripcion,
        miniatura: miniatura,
        duracionSeg: duracionSeg ?? this.duracionSeg,
        publicado: publicado,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'titulo': titulo,
        'canal': canal,
        'descripcion': descripcion,
        'miniatura': miniatura,
        'duracionSeg': duracionSeg,
        'publicado': publicado?.toIso8601String(),
      };

  factory VideoYouTube.fromJson(Map<String, dynamic> j) => VideoYouTube(
        id: j['id'] as String,
        titulo: j['titulo'] as String,
        canal: j['canal'] as String,
        descripcion: j['descripcion'] as String? ?? '',
        miniatura: j['miniatura'] as String? ?? '',
        duracionSeg: j['duracionSeg'] as int? ?? 0,
        publicado: DateTime.tryParse(j['publicado'] as String? ?? ''),
      );
}

/// Pista de música: de Jamendo (online) o incluida en la app (sin conexión).
class PistaMusica {
  final String id;
  final String titulo;
  final String artista;
  final int duracionSeg;
  final String? portada;
  final String audio; // URL (Jamendo) o ruta del asset (local)
  final bool local;
  final String? licencia;
  final String? enlace;

  const PistaMusica({
    required this.id,
    required this.titulo,
    required this.artista,
    required this.audio,
    this.duracionSeg = 0,
    this.portada,
    this.local = false,
    this.licencia,
    this.enlace,
  });

  /// Ítem de https://api.jamendo.com/v3.0/tracks
  factory PistaMusica.desdeJamendo(Map<String, dynamic> j) => PistaMusica(
        id: 'jamendo:${j['id']}',
        titulo: j['name'] as String? ?? 'Sin título',
        artista: j['artist_name'] as String? ?? 'Artista desconocido',
        duracionSeg: (j['duration'] as num?)?.toInt() ?? 0,
        portada: (j['album_image'] as String?)?.isNotEmpty == true
            ? j['album_image'] as String
            : j['image'] as String?,
        audio: j['audio'] as String? ?? '',
        licencia: j['license_ccurl'] as String?,
        enlace: j['shareurl'] as String?,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'titulo': titulo,
        'artista': artista,
        'duracionSeg': duracionSeg,
        'portada': portada,
        'audio': audio,
        'local': local,
        'licencia': licencia,
        'enlace': enlace,
      };

  factory PistaMusica.fromJson(Map<String, dynamic> j) => PistaMusica(
        id: j['id'] as String,
        titulo: j['titulo'] as String,
        artista: j['artista'] as String,
        duracionSeg: j['duracionSeg'] as int? ?? 0,
        portada: j['portada'] as String?,
        audio: j['audio'] as String,
        local: j['local'] as bool? ?? false,
        licencia: j['licencia'] as String?,
        enlace: j['enlace'] as String?,
      );

  String get duracion => duracionSeg == 0 ? '' : duracionTexto(duracionSeg);
}
