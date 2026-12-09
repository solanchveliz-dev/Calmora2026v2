import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import '../config/env.dart';
import '../db/database_helper.dart';
import '../models/bienestar.dart';
import '../utils/texto.dart';
import 'supabase_service.dart';

class YouTubeException implements Exception {
  final String mensaje;
  const YouTubeException(this.mensaje);
  @override
  String toString() => mensaje;
}

class ResultadoVideos {
  final List<VideoYouTube> videos;
  final String? siguientePagina;
  final bool desdeCache;
  final String? aviso;
  const ResultadoVideos(this.videos,
      {this.siguientePagina, this.desdeCache = false, this.aviso});
}

/// Videos reales con YouTube Data API v3.
///
/// - search.list (100 unidades de cuota) busca los videos.
/// - videos.list (1 unidad) trae la duración de esos videos.
/// Para cuidar la cuota diaria (10 000 unidades) cada respuesta se guarda
/// 12 horas en SQLite, el buscador espera a que dejes de escribir
/// (debounce) y se pagina con "Cargar más".
class YouTubeService {
  YouTubeService._();
  static final YouTubeService instancia = YouTubeService._();

  final _db = DatabaseHelper.instancia;

  /// Categorías → búsqueda en YouTube.
  static const categorias = {
    'Estrés académico': 'cómo manejar el estrés académico estudiantes',
    'Respiración': 'técnicas de respiración para calmar la ansiedad',
    'Meditación': 'meditación guiada para estudiantes',
    'Organización': 'cómo organizar el tiempo para estudiar',
    'Concentración': 'técnicas de concentración para estudiar',
    'Descanso': 'higiene del sueño consejos para dormir mejor',
    'Bienestar': 'bienestar emocional consejos jóvenes',
  };

  Future<ResultadoVideos> buscar(String consulta, {String? pagina}) async {
    if (!Env.youtubeConfigurado) {
      throw const YouTubeException(
          'Falta configurar YOUTUBE_API_KEY en el archivo .env para ver videos reales.');
    }
    final q = consulta.trim();
    final clave = 'yt:${q.toLowerCase()}:${pagina ?? ''}';
    final enCache = await _db.leerCache(clave, maxEdad: const Duration(hours: 12));
    if (enCache != null) return _desdeJson(enCache, desdeCache: true);

    try {
      final busqueda = await _llamar('search', {
        'part': 'snippet',
        'type': 'video',
        'maxResults': '12',
        'q': q,
        'relevanceLanguage': 'es',
        'safeSearch': 'strict',
        'videoEmbeddable': 'true',
        if (pagina != null) 'pageToken': pagina,
      });
      var videos = ((busqueda['items'] as List?) ?? const [])
          .map((e) => VideoYouTube.desdeBusqueda(e as Map<String, dynamic>))
          .where((v) => v.id.isNotEmpty)
          .toList();

      if (videos.isNotEmpty) {
        final detalles = await _llamar('videos', {
          'part': 'contentDetails,snippet',
          'id': videos.map((v) => v.id).join(','),
        });
        final porId = {
          for (final it in (detalles['items'] as List? ?? const []))
            (it as Map<String, dynamic>)['id'] as String: it
        };
        videos = [
          for (final v in videos)
            v.conDetalles(
              duracionSeg: _duracion(porId[v.id]),
              descripcion: (porId[v.id]?['snippet'] as Map?)?['description'] as String?,
            )
        ];
      }
      final resultado = {
        'videos': videos.map((v) => v.toJson()).toList(),
        'siguiente': busqueda['nextPageToken'],
      };
      final texto = jsonEncode(resultado);
      await _db.guardarCache(clave, texto);
      return _desdeJson(texto);
    } catch (e) {
      // Si falla (sin internet o sin cuota) se usa la última copia guardada.
      final vieja = await _db.leerCache(clave);
      if (vieja != null) {
        return _desdeJson(vieja,
            desdeCache: true, aviso: 'Mostrando videos guardados. ${_mensaje(e)}');
      }
      throw YouTubeException(_mensaje(e));
    }
  }

  int _duracion(Map<String, dynamic>? item) =>
      duracionIso8601((item?['contentDetails'] as Map?)?['duration'] as String?);

  ResultadoVideos _desdeJson(String texto, {bool desdeCache = false, String? aviso}) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return ResultadoVideos(
      (j['videos'] as List)
          .map((e) => VideoYouTube.fromJson(e as Map<String, dynamic>))
          .toList(),
      siguientePagina: j['siguiente'] as String?,
      desdeCache: desdeCache,
      aviso: aviso,
    );
  }

  Future<Map<String, dynamic>> _llamar(String endpoint, Map<String, String> params) async {
    if (Env.youtubeViaSupabase) {
      // La API key está en el servidor (Edge Function "youtube").
      final r = await SupabaseService.cliente.functions
          .invoke('youtube', body: {'endpoint': endpoint, 'params': params});
      final data = r.data;
      if (data is Map && data['error'] != null) throw YouTubeException(_error(data));
      return (data is String ? jsonDecode(data) : data) as Map<String, dynamic>;
    }
    final uri = Uri.https(
        'www.googleapis.com', '/youtube/v3/$endpoint', {...params, 'key': Env.youtubeApiKey});
    final headers = <String, String>{'Accept': 'application/json'};
    if (Env.youtubeAndroidCert.isNotEmpty) {
      // Necesario si la API key está restringida a la app Android.
      headers['X-Android-Package'] = Env.paqueteAndroid;
      headers['X-Android-Cert'] = Env.youtubeAndroidCert.replaceAll(':', '').toUpperCase();
    }
    final r = await http.get(uri, headers: headers).timeout(const Duration(seconds: 10));
    final cuerpo = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    if (r.statusCode != 200) throw YouTubeException(_error(cuerpo));
    return cuerpo;
  }

  String _error(Map cuerpo) {
    final err = cuerpo['error'];
    final razon = err is Map
        ? (((err['errors'] as List?)?.firstOrNull as Map?)?['reason'] as String? ??
            err['status'] as String? ??
            '')
        : '$err';
    final msg = err is Map ? (err['message'] as String? ?? '') : '';
    if (razon.contains('quota')) {
      return 'Se agotó la cuota diaria de YouTube. Vuelve a intentarlo mañana.';
    }
    if (razon.contains('keyInvalid') || msg.contains('API key not valid')) {
      return 'La API key de YouTube no es válida. Revisa YOUTUBE_API_KEY.';
    }
    if (razon.contains('accessNotConfigured') || msg.contains('has not been used')) {
      return 'Activa "YouTube Data API v3" en tu proyecto de Google Cloud.';
    }
    if (msg.contains('Android client application')) {
      return 'La API key está restringida a Android: agrega YOUTUBE_ANDROID_CERT en .env.';
    }
    return 'YouTube respondió con un error: $msg';
  }

  String _mensaje(Object e) {
    if (e is YouTubeException) return e.mensaje;
    if (e is FunctionException) return 'La función de videos no respondió (${e.status}).';
    if (SupabaseService.esErrorDeRed(e)) return 'Sin conexión a internet.';
    return 'No se pudieron cargar los videos.';
  }
}
