import 'package:flutter/material.dart';

import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'evaluacion_antes_screen.dart';
import 'medicion_screen.dart';
import 'musica_screen.dart';
import 'recomendacion_screen.dart';
import 'videos_screen.dart';

/// Centro de herramientas de calma.
///
/// "Sesión guiada" pasa por la evaluación inicial y final (se guarda en la
/// tabla sesiones). Las bibliotecas también se pueden abrir libremente.
class HerramientasTab extends StatelessWidget {
  const HerramientasTab({super.key});

  @override
  Widget build(BuildContext context) {
    Future<void> ir(Widget w) async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
      Sesion.avisarCambios();
    }

    return Fondo(
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const Text('Herramientas de calma', style: T.titulo),
            const Text('Elige cómo quieres recuperar la calma.', style: T.cuerpo),
            const SizedBox(height: 18),
            Tarjeta(
              degradado: C.degradadoTarjeta,
              onTap: () => ir(const RecomendacionScreen()),
              child: const Row(children: [
                IconoCaja(Icons.auto_awesome_rounded, color: C.lila, tamano: 48),
                SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('¿No sabes por dónde empezar?',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                    SizedBox(height: 2),
                    Text('Te sugerimos una herramienta según tu estado.',
                        style: TextStyle(color: C.lila, fontSize: 13)),
                  ]),
                ),
                Text('›', style: TextStyle(fontSize: 28, color: C.lila)),
              ]),
            ),
            const SizedBox(height: 18),
            const Text('Sesiones guiadas', style: T.subtitulo),
            const Text('Con evaluación de ánimo antes y después.', style: T.pequeno),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: [
                _Herramienta(Icons.air_rounded, 'Respiración 4-7-8', '4 minutos', C.cian,
                    () => ir(const EvaluacionAntesScreen(tipo: 'Respiración'))),
                _Herramienta(Icons.music_note_rounded, 'Música', 'Jamendo · online',
                    C.morado, () => ir(const EvaluacionAntesScreen(tipo: 'Música'))),
                _Herramienta(Icons.play_circle_outline_rounded, 'Videos', 'YouTube',
                    C.azul, () => ir(const EvaluacionAntesScreen(tipo: 'Video'))),
                _Herramienta(Icons.vibration_rounded, 'Vibración', 'Pulsera simulada',
                    C.rosa, () => ir(const EvaluacionAntesScreen(tipo: 'Vibración'))),
              ],
            ),
            const SizedBox(height: 18),
            const Text('Explorar', style: T.subtitulo),
            const SizedBox(height: 10),
            FilaOpcion(
                icono: Icons.library_music_outlined,
                titulo: 'Biblioteca musical',
                subtitulo: 'Relajación, concentración, meditación, sueño…',
                color: C.morado,
                onTap: () => ir(const MusicaScreen())),
            FilaOpcion(
                icono: Icons.video_library_outlined,
                titulo: 'Biblioteca de videos',
                subtitulo: 'Estrés académico, respiración, organización…',
                color: C.azul,
                onTap: () => ir(const VideosScreen())),
            FilaOpcion(
                icono: Icons.monitor_heart_outlined,
                titulo: 'Medir mi estrés',
                subtitulo: 'Medición simulada con la pulsera',
                color: C.turquesa,
                onTap: () => ir(const MedicionScreen())),
          ],
        ),
      ),
    );
  }
}

class _Herramienta extends StatelessWidget {
  final IconData icono;
  final String titulo, subtitulo;
  final Color color;
  final VoidCallback onTap;
  const _Herramienta(this.icono, this.titulo, this.subtitulo, this.color, this.onTap);

  @override
  Widget build(BuildContext context) => Tarjeta(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconoCaja(icono, color: color, tamano: 46),
          const Spacer(),
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 2),
          Text(subtitulo, style: T.pequeno),
        ]),
      );
}
