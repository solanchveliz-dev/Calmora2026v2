import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/bienestar.dart';
import '../models/modelos.dart';
import '../repositories/bienestar_repository.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'resultado_screen.dart';

/// Alerta discreta cuando el nivel de estrés es alto.
class AlertaEstresScreen extends StatefulWidget {
  final RegistroEstres registro;
  const AlertaEstresScreen({super.key, required this.registro});

  @override
  State<AlertaEstresScreen> createState() => _AlertaEstresScreenState();
}

class _AlertaEstresScreenState extends State<AlertaEstresScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _brillo = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact(); // vibración discreta
  }

  @override
  void dispose() {
    _brillo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Fondo(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: Column(children: [
              const Spacer(),
              AnimatedBuilder(
                animation: _brillo,
                builder: (_, child) => Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: C.morado, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: alfa(C.morado, .25 + _brillo.value * .4),
                          blurRadius: 30 + _brillo.value * 30,
                          spreadRadius: _brillo.value * 6),
                    ],
                  ),
                  child: child,
                ),
                child: const Icon(Icons.notifications_none_rounded, size: 72, color: C.lila),
              ),
              const SizedBox(height: 36),
              const Text('¡Nivel de estrés alto!',
                  textAlign: TextAlign.center, style: T.titulo),
              const SizedBox(height: 12),
              Text(
                'Hemos detectado un aumento en tu estrés '
                '(${widget.registro.nivel}/100). ¿Quieres hacer una pausa?',
                textAlign: TextAlign.center,
                style: T.cuerpo.copyWith(fontSize: 15.5),
              ),
              const Spacer(),
              BotonPildora(
                texto: 'Ver recomendación',
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ResultadoScreen(registro: widget.registro)),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () async {
                  // Crea una pausa real en la agenda dentro de 30 minutos; el
                  // centro de notificaciones la recordará cuando llegue la hora.
                  final messenger = ScaffoldMessenger.of(context);
                  final navegador = Navigator.of(context);
                  final t = DateTime.now().add(const Duration(minutes: 30));
                  await AgendaRepository.instancia.guardar(ActividadAgenda(
                    usuarioId: Sesion.id,
                    titulo: 'Pausa para respirar',
                    descripcion: 'Programada después de una alerta de estrés alto.',
                    tipo: 'Pausa de descanso',
                    fechaEvento: t,
                    hora: hora(t),
                    prioridad: 'Media',
                  ));
                  navegador.pop();
                  messenger.showSnackBar(SnackBar(
                      content: Text('Agendamos una pausa a las ${hora(t)} (Bienestar › Agenda)')));
                },
                child: const Text('Ahora no', style: TextStyle(color: C.texto2)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
