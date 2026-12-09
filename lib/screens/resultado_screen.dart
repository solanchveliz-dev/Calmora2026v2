import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'recomendacion_screen.dart';

/// Recomendación según el estado.
String recomendacionTexto(String estado) => switch (estado) {
      'Tranquilo' => 'Vas muy bien. Te recomendamos escuchar música relajante para mantener tu calma.',
      'Moderado' => 'Te recomendamos realizar un ejercicio de respiración.',
      _ => 'Te recomendamos un ejercicio de respiración acompañado de vibración calmante.',
    };

class ResultadoScreen extends StatelessWidget {
  final RegistroEstres registro;
  const ResultadoScreen({super.key, required this.registro});

  @override
  Widget build(BuildContext context) {
    final color = C.estado(registro.estado);
    return Scaffold(
      appBar: barra(context, 'Resultado'),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(children: [
              const Spacer(),
              MedidorSemicircular(
                nivel: registro.nivel,
                ancho: 280,
                centro: Carita(animo: animoDeEstado(registro.estado), tamano: 64, color: color),
              ),
              const SizedBox(height: 10),
              const Text('Nivel de estrés', style: T.cuerpo),
              Text(registro.estado,
                  style: T.titulo.copyWith(fontSize: 34, color: color)),
              Text('${registro.nivel} / 100',
                  style: const TextStyle(color: C.texto2, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('Dato simulado por la pulsera · no es un diagnóstico',
                  style: TextStyle(color: C.texto3, fontSize: 12)),
              const Spacer(),
              Tarjeta(
                child: Row(children: [
                  const IconoCaja(Icons.lightbulb_outline_rounded, color: C.amarillo),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Text(recomendacionTexto(registro.estado), style: T.cuerpo)),
                ]),
              ),
              const SizedBox(height: 24),
              BotonPildora(
                texto: 'Ver opciones',
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => RecomendacionScreen(estado: registro.estado)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Ahora no', style: TextStyle(color: C.texto2)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
