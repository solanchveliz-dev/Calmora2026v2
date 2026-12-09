import 'package:flutter/material.dart';

import 'evaluacion_despues_screen.dart';
import 'musica_screen.dart';
import 'respiracion_screen.dart';
import 'sesion_curso_screen.dart';
import 'videos_screen.dart';

/// Abre la herramienta de calma según el tipo de sesión.
void abrirHerramienta(BuildContext context, String tipo,
    {int? sesionId, bool reemplazar = false}) {
  final Widget pantalla = switch (tipo) {
    'Respiración' => RespiracionScreen(sesionId: sesionId),
    'Música' => MusicaScreen(sesionId: sesionId),
    'Vibración' => SesionCursoScreen(sesionId: sesionId),
    _ => VideosScreen(sesionId: sesionId),
  };
  final ruta = MaterialPageRoute(builder: (_) => pantalla);
  reemplazar ? Navigator.pushReplacement(context, ruta) : Navigator.push(context, ruta);
}

/// Termina una herramienta: si viene de una sesión, va a Evaluación (después).
void terminarHerramienta(BuildContext context, int? sesionId, int duracionSeg) {
  if (sesionId == null) {
    Navigator.pop(context);
    return;
  }
  Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) =>
          EvaluacionDespuesScreen(sesionId: sesionId, duracionSeg: duracionSeg),
    ),
  );
}
