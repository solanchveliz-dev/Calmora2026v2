import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/env.dart';
import '../db/database_helper.dart';
import '../models/bienestar.dart';
import 'supabase_service.dart';

/// Música de relajación.
///
/// - Online: Jamendo API v3 (música con licencias Creative Commons). El
///   uso gratuito de la API es para proyectos no comerciales y exige mostrar
///   el artista y la licencia de cada pista (la app lo hace).
/// - Sin conexión: 6 pistas incluidas en assets/audio.
///
/// También es el reproductor compartido (audioplayers): la lista y la
/// pantalla del reproductor escuchan los mismos ValueNotifier.
class MusicService {
  MusicService._();
  static final MusicService instancia = MusicService._();

  final _db = DatabaseHelper.instancia;
  final AudioPlayer _player = AudioPlayer();
  bool _escuchando = false;

  final actual = ValueNotifier<PistaMusica?>(null);
  final reproduciendo = ValueNotifier<bool>(false);
  final cargando = ValueNotifier<bool>(false);
  final posicion = ValueNotifier<Duration>(Duration.zero);
  final duracion = ValueNotifier<Duration>(Duration.zero);
  final error = ValueNotifier<String?>(null);

  List<PistaMusica> _cola = const [];
  int _indice = 0;

  /// Categoría → etiquetas de Jamendo.
  static const categorias = {
    'Relajación': 'relaxation calm',
    'Concentración': 'ambient piano',
    'Meditación': 'meditation',
    'Sueño': 'sleep ambient',
    'Instrumental': 'instrumental piano',
    'Naturaleza': 'nature',
  };

  static const pistasLocales = {
    'Relajación': [
      PistaMusica(id: 'local:relajacion_1', titulo: 'Amanecer sereno', artista: 'Calmora',
          audio: 'audio/relajacion_1.wav', duracionSeg: 40, local: true),
      PistaMusica(id: 'local:relajacion_2', titulo: 'Campanas de agua', artista: 'Calmora',
          audio: 'audio/relajacion_2.wav', duracionSeg: 40, local: true),
    ],
    'Concentración': [
      PistaMusica(id: 'local:concentracion_1', titulo: 'Mente clara', artista: 'Calmora',
          audio: 'audio/concentracion_1.wav', duracionSeg: 40, local: true),
      PistaMusica(id: 'local:concentracion_2', titulo: 'Lluvia de estudio', artista: 'Calmora',
          audio: 'audio/concentracion_2.wav', duracionSeg: 40, local: true),
    ],
    'Sueño': [
      PistaMusica(id: 'local:sueno_1', titulo: 'Noche tranquila', artista: 'Calmora',
          audio: 'audio/sueno_1.wav', duracionSeg: 40, local: true),
      PistaMusica(id: 'local:sueno_2', titulo: 'Cielo estrellado', artista: 'Calmora',
          audio: 'audio/sueno_2.wav', duracionSeg: 40, local: true),
    ],
  };

  static List<PistaMusica> localesDe(String categoria) => switch (categoria) {
        'Concentración' || 'Instrumental' => pistasLocales['Concentración']!,
        'Sueño' || 'Meditación' => pistasLocales['Sueño']!,
        _ => pistasLocales['Relajación']!,
      };

  // ---------------------------------------------------------- CATÁLOGO

  /// GET https://api.jamendo.com/v3.0/tracks/
  Future<({List<PistaMusica> pistas, bool sinConexion, String? aviso})> buscar(
      String categoria, {int offset = 0}) async {
    if (!Env.jamendoConfigurado) {
      return (
        pistas: localesDe(categoria),
        sinConexion: true,
        aviso: 'Configura JAMENDO_CLIENT_ID en .env para escuchar música online.'
      );
    }
    final clave = 'jamendo:$categoria:$offset';
    final cache = await _db.leerCache(clave, maxEdad: const Duration(hours: 24));
    if (cache != null) return (pistas: _decodificar(cache), sinConexion: false, aviso: null);

    try {
      final uri = Uri.https('api.jamendo.com', '/v3.0/tracks/', {
        'client_id': Env.jamendoClientId,
        'format': 'json',
        'limit': '20',
        'offset': '$offset',
        'fuzzytags': categorias[categoria] ?? 'relaxation',
        'vocalinstrumental': 'instrumental',
        'audioformat': 'mp32',
        'imagesize': '300',
        'order': 'popularity_total',
      });
      final r = await http.get(uri).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final cab = (j['headers'] as Map?) ?? const {};
      if (cab['status'] != 'success') {
        throw Exception(cab['error_message'] ?? 'Jamendo rechazó la petición');
      }
      final pistas = ((j['results'] as List?) ?? const [])
          .map((e) => PistaMusica.desdeJamendo(e as Map<String, dynamic>))
          .where((p) => p.audio.startsWith('http'))
          .toList();
      await _db.guardarCache(clave, jsonEncode(pistas.map((p) => p.toJson()).toList()));
      return (pistas: pistas, sinConexion: false, aviso: null);
    } catch (e) {
      final vieja = await _db.leerCache(clave);
      if (vieja != null) {
        return (
          pistas: _decodificar(vieja),
          sinConexion: true,
          aviso: 'Mostrando la última lista guardada (necesitas internet para escucharla).'
        );
      }
      return (
        pistas: localesDe(categoria),
        sinConexion: true,
        aviso: SupabaseService.esErrorDeRed(e)
            ? 'Sin conexión: pistas incluidas en la app.'
            : 'No se pudo cargar Jamendo ($e). Pistas incluidas en la app.'
      );
    }
  }

  List<PistaMusica> _decodificar(String texto) => (jsonDecode(texto) as List)
      .map((e) => PistaMusica.fromJson(e as Map<String, dynamic>))
      .toList();

  // -------------------------------------------------------- REPRODUCTOR

  void _escuchar() {
    if (_escuchando) return;
    _escuchando = true;
    _player.setReleaseMode(ReleaseMode.stop);
    _player.onPlayerStateChanged.listen((s) => reproduciendo.value = s == PlayerState.playing);
    _player.onPositionChanged.listen((p) => posicion.value = p);
    _player.onDurationChanged.listen((d) => duracion.value = d);
    _player.onPlayerComplete.listen((_) {
      if (_indice < _cola.length - 1) {
        siguiente();
      } else {
        posicion.value = Duration.zero;
      }
    });
  }

  bool get haySiguiente => _indice < _cola.length - 1;
  bool get hayAnterior => _indice > 0;

  Future<void> reproducir(List<PistaMusica> cola, int indice) async {
    _escuchar();
    _cola = List.unmodifiable(cola);
    _indice = indice.clamp(0, cola.length - 1);
    await _tocarActual();
  }

  Future<void> _tocarActual() async {
    final p = _cola[_indice];
    actual.value = p;
    posicion.value = Duration.zero;
    duracion.value = Duration(seconds: p.duracionSeg);
    error.value = null;
    cargando.value = true;
    try {
      await _player.stop();
      await _player.play(p.local ? AssetSource(p.audio) : UrlSource(p.audio));
    } catch (e) {
      error.value = p.local
          ? 'No se pudo reproducir la pista.'
          : 'No se pudo reproducir: revisa tu conexión a internet.';
    } finally {
      cargando.value = false;
    }
  }

  Future<void> alternar() async {
    if (actual.value == null) return;
    reproduciendo.value ? await _player.pause() : await _player.resume();
  }

  Future<void> siguiente() async {
    if (!haySiguiente) return;
    _indice++;
    await _tocarActual();
  }

  Future<void> anterior() async {
    // Si ya avanzó más de 3 s, vuelve al inicio de la misma pista.
    if (posicion.value > const Duration(seconds: 3) || !hayAnterior) {
      await _player.seek(Duration.zero);
      return;
    }
    _indice--;
    await _tocarActual();
  }

  Future<void> irA(Duration d) => _player.seek(d);

  Future<void> detener() async {
    if (actual.value == null) return;
    await _player.stop();
    actual.value = null;
    reproduciendo.value = false;
    posicion.value = Duration.zero;
  }
}
