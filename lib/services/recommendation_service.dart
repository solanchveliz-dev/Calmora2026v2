import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../sesion.dart';
import '../theme.dart';

class Recomendacion {
  /// Tipo de sesión: Respiración, Música, Vibración o Video.
  final String tipo;
  final String titulo;
  final String motivo;
  final IconData icono;
  final Color color;
  final bool principal;
  const Recomendacion(this.tipo, this.titulo, this.motivo, this.icono, this.color,
      {this.principal = false});
}

/// Recomendaciones con REGLAS simples (no es un diagnóstico médico):
/// nivel de estrés simulado + preferencias + agenda + último registro
/// del diario emocional.
class RecommendationService {
  RecommendationService._();
  static final RecommendationService instancia = RecommendationService._();

  final _db = DatabaseHelper.instancia;

  static const aviso =
      'Sugerencias generales de bienestar. Calmora no realiza diagnósticos médicos. '
      'Si el malestar continúa, busca a un profesional de la salud.';

  static const _claves = {
    'Respiración': 'respiracion',
    'Música': 'musica',
    'Video': 'videos',
    'Vibración': 'vibracion',
  };

  Future<({String estado, List<Recomendacion> lista})> calcular({String? estado}) async {
    final id = Sesion.id;
    final pref = await _db.obtenerPreferencias(id);
    estado ??= (await _db.ultimoRegistro(id))?.estado ?? 'Moderado';

    final hoy = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day);
    final proximas = await _db.listarActividades(id,
        desde: inicio, hasta: inicio.add(const Duration(days: 3)), completado: false);
    final examen = proximas
        .where((a) => a.tipo == 'Examen' || a.tipo == 'Exposición' ||
            a.tipo == 'Entrega de proyecto')
        .firstOrNull;
    final diario = await _db.listarDiario(id);
    final ultimaEmocion = diario.isNotEmpty &&
            hoy.difference(diario.first.fecha).inHours < 24
        ? diario.first.emocion
        : null;

    final lista = <Recomendacion>[];
    void agregar(Recomendacion r) {
      if (!pref[_claves[r.tipo]!]) return;
      if (lista.any((x) => x.tipo == r.tipo)) return;
      lista.add(r);
    }

    switch (estado) {
      case 'Alto':
        agregar(const Recomendacion('Respiración', 'Respiración guiada 4-7-8',
            'Tu nivel simulado es alto: respirar lento ayuda a bajar el ritmo.',
            Icons.air_rounded, C.cian, principal: true));
        agregar(const Recomendacion('Vibración', 'Vibración calmante',
            'Un ritmo suave para acompañar tu respiración.',
            Icons.vibration_rounded, C.rosa));
        agregar(const Recomendacion('Música', 'Música relajante',
            'Sonidos tranquilos para hacer una pausa.',
            Icons.music_note_rounded, C.morado));
      case 'Moderado':
        agregar(const Recomendacion('Respiración', 'Respiración guiada 4-7-8',
            '4 minutos para volver a la calma.', Icons.air_rounded, C.cian,
            principal: true));
        agregar(const Recomendacion('Música', 'Música para concentrarte',
            'Ideal si vas a seguir estudiando.', Icons.music_note_rounded, C.morado));
        agregar(const Recomendacion('Video', 'Videos de bienestar',
            'Consejos cortos para manejar el estrés.',
            Icons.play_circle_outline_rounded, C.azul));
      default:
        agregar(const Recomendacion('Música', 'Música relajante',
            'Mantén tu calma con sonidos suaves.', Icons.music_note_rounded, C.morado,
            principal: true));
        agregar(const Recomendacion('Video', 'Videos de hábitos saludables',
            'Aprovecha para aprender algo nuevo.',
            Icons.play_circle_outline_rounded, C.azul));
    }

    if (examen != null) {
      agregar(Recomendacion('Video', 'Organiza tu estudio',
          'Tienes "${examen.titulo}" pronto. Mira técnicas de organización.',
          Icons.event_note_rounded, C.amarillo));
    }
    if (ultimaEmocion == 'Cansado') {
      agregar(const Recomendacion('Música', 'Música para descansar',
          'Hoy anotaste que te sientes cansado.', Icons.bedtime_outlined, C.lila));
    }
    if (ultimaEmocion == 'Ansioso' || ultimaEmocion == 'Estresado') {
      agregar(const Recomendacion('Respiración', 'Respiración guiada',
          'Hoy anotaste ansiedad o estrés en tu diario.', Icons.air_rounded, C.cian));
    }
    // Si quedó vacía por las preferencias, se ofrece lo que esté activo.
    if (lista.isEmpty) {
      for (final e in _claves.entries) {
        agregar(Recomendacion(e.key, e.key, 'Herramienta disponible',
            Icons.spa_outlined, C.turquesa));
      }
    }
    return (estado: estado, lista: lista);
  }
}
