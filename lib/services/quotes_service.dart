import 'dart:convert';
import 'dart:math';

import '../db/database_helper.dart';
import '../models/bienestar.dart' show fechaSql;
import '../models/modelos.dart';
import 'api_service.dart';

/// Frases para el bienestar: filtra el contenido de DummyJSON, lo guarda en
/// SQLite (caché) y usa frases de respaldo cuando no hay internet.
///
/// DummyJSON tiene frases de temas muy variados (y en inglés), por eso solo
/// se muestran las que hablan de calma, constancia, esperanza, etc. No son
/// recomendaciones psicológicas: son frases de motivación.
class QuotesService {
  QuotesService._();
  static final QuotesService instancia = QuotesService._();

  final _api = ApiService.instancia;
  final _db = DatabaseHelper.instancia;
  final _rnd = Random();

  static const _temasPositivos = [
    'calm', 'peace', 'mind', 'happ', 'hope', 'strength', 'courage', 'patien',
    'breath', 'rest', 'smile', 'kind', 'grat', 'joy', 'heal', 'grow', 'believe',
    'learn', 'worry', 'relax', 'present', 'moment', 'today', 'yourself', 'balance',
    'focus', 'effort', 'persist', 'step', 'journey', 'progress', 'dream', 'better',
    'courage', 'gentle', 'confiden', 'success', 'practice', 'begin', 'start',
  ];
  static const _temasEvitar = [
    'death', 'die', 'dying', 'dead', 'kill', 'war', 'suicide', 'hate', 'blood',
    'gun', 'enemy', 'sex', 'drunk', 'hell', 'damn', 'weapon', 'murder', 'alcohol',
    'drug', 'fight', 'grave', 'god', 'religion', 'money', 'rich', 'politic', 'stupid',
  ];

  /// true si la frase es adecuada para una app de bienestar estudiantil.
  static bool esApropiada(Frase f) {
    final t = ' ${f.texto.toLowerCase()} ';
    if (f.texto.length > 220) return false;
    if (_temasEvitar.any((p) => RegExp('\\b$p').hasMatch(t))) return false;
    return _temasPositivos.any(t.contains);
  }

  /// Frase del día: se elige una vez por día y se guarda en caché.
  Future<({Frase frase, bool sinConexion})> fraseDelDia({bool nueva = false}) async {
    final clave = 'frase_dia_${fechaSql(DateTime.now())}';
    if (!nueva) {
      final guardada = await _db.leerCache(clave);
      if (guardada != null) {
        return (frase: Frase.fromMap(jsonDecode(guardada) as Map<String, Object?>),
            sinConexion: false);
      }
    }
    try {
      Frase? elegida;
      // GET /quotes/random hasta encontrar una frase apropiada.
      for (var i = 0; i < 6 && elegida == null; i++) {
        final f = await _api.fraseAleatoria();
        if (esApropiada(f)) elegida = f;
      }
      if (elegida == null) {
        final cat = await catalogo();
        if (cat.frases.isNotEmpty) elegida = cat.frases[_rnd.nextInt(cat.frases.length)];
      }
      elegida ??= _respaldo[_rnd.nextInt(_respaldo.length)];
      await _db.guardarFrases([elegida]);
      await _db.guardarCache(clave, jsonEncode(elegida.toMap()));
      return (frase: elegida, sinConexion: false);
    } catch (_) {
      return (frase: await _fraseLocal(), sinConexion: true);
    }
  }

  /// Catálogo de frases (GET /quotes) ya filtrado. [pagina] avanza de a 100.
  Future<({List<Frase> frases, bool sinConexion})> catalogo({int pagina = 0}) async {
    try {
      final r = await _api.listarFrases(limit: 100, skip: (pagina * 100) % 1400);
      final buenas = r.frases.where(esApropiada).toList();
      await _db.guardarFrases(buenas);
      return (frases: buenas, sinConexion: false);
    } catch (_) {
      var locales = (await _db.listarFrases(limite: 300)).where(esApropiadaOLocal).toList();
      if (locales.isEmpty) {
        await _db.guardarFrases(_respaldo);
        locales = List.of(_respaldo);
      }
      return (frases: locales, sinConexion: true);
    }
  }

  /// Las frases de respaldo (id ≥ 9000) siempre se aceptan.
  static bool esApropiadaOLocal(Frase f) => f.id >= 9000 || esApropiada(f);

  Future<Frase> _fraseLocal() async {
    final locales = (await _db.listarFrases(limite: 300)).where(esApropiadaOLocal).toList();
    if (locales.isNotEmpty) return locales[_rnd.nextInt(locales.length)];
    await _db.guardarFrases(_respaldo);
    return _respaldo[_rnd.nextInt(_respaldo.length)];
  }

  /// Frases incluidas en la app para usarla sin internet.
  static const _respaldo = [
    Frase(id: 9001, texto: 'Respira. Es solo un mal día, no una mala vida.', autor: 'Anónimo'),
    Frase(id: 9002, texto: 'La calma también es una forma de avanzar.', autor: 'Anónimo'),
    Frase(id: 9003, texto: 'Un paso a la vez también es progreso.', autor: 'Anónimo'),
    Frase(id: 9004, texto: 'Descansar no es rendirse; es recargar energía.', autor: 'Anónimo'),
    Frase(id: 9005, texto: 'Tu valor no depende de una nota.', autor: 'Anónimo'),
    Frase(id: 9006, texto: 'Inhala calma, exhala tensión.', autor: 'Anónimo'),
    Frase(id: 9007, texto: 'Lo que hoy te preocupa, mañana será experiencia.', autor: 'Anónimo'),
    Frase(id: 9008, texto: 'Pedir ayuda también es una muestra de fortaleza.', autor: 'Anónimo'),
  ];
}
