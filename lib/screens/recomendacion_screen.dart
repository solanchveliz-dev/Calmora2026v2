import 'package:flutter/material.dart';

import '../services/recommendation_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'evaluacion_antes_screen.dart';

/// Recomendación personalizada con reglas (RecommendationService): nivel de
/// estrés simulado + preferencias + agenda + diario emocional.
class RecomendacionScreen extends StatefulWidget {
  final String? estado;
  const RecomendacionScreen({super.key, this.estado});

  @override
  State<RecomendacionScreen> createState() => _RecomendacionScreenState();
}

class _RecomendacionScreenState extends State<RecomendacionScreen> {
  late final _futuro = RecommendationService.instancia.calcular(estado: widget.estado);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, ''),
      body: Fondo(
        child: FutureBuilder(
          future: _futuro,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const ListaSkeleton(cantidad: 4);
            }
            if (snap.hasError) {
              return Center(
                  child: EstadoError(mensaje: 'No se pudieron calcular las recomendaciones.',
                      onReintentar: () => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => RecomendacionScreen(estado: widget.estado)))));
            }
            final r = snap.data!;
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
              children: [
                const Icon(Icons.auto_awesome_rounded, color: C.lila, size: 40),
                const SizedBox(height: 10),
                const Text('Recomendación\npersonalizada',
                    textAlign: TextAlign.center, style: T.titulo),
                const SizedBox(height: 8),
                Text('Según tu nivel de estrés (${r.estado.toLowerCase()}), te sugerimos:',
                    textAlign: TextAlign.center, style: T.cuerpo),
                const SizedBox(height: 24),
                for (final o in r.lista)
                  FilaOpcion(
                    icono: o.icono,
                    color: o.color,
                    titulo: o.titulo,
                    subtitulo: o.motivo,
                    destacada: o.principal,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => EvaluacionAntesScreen(tipo: o.tipo)),
                    ),
                  ),
                const SizedBox(height: 14),
                const Aviso(RecommendationService.aviso,
                    icono: Icons.health_and_safety_outlined, color: C.lila),
              ],
            );
          },
        ),
      ),
    );
  }
}
