import 'package:flutter/material.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../services/notification_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'agenda_form_screen.dart';

/// Recordatorios de descanso: son actividades de tipo "Pausa de descanso"
/// en la agenda. El centro de notificaciones avisa cuando llega la hora.
class RecordatoriosScreen extends StatefulWidget {
  const RecordatoriosScreen({super.key});

  @override
  State<RecordatoriosScreen> createState() => _RecordatoriosScreenState();
}

class _RecordatoriosScreenState extends State<RecordatoriosScreen> {
  final _repo = AgendaRepository.instancia;
  List<ActividadAgenda>? _pausas;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final n = DateTime.now();
    final l = await _repo.listar(
        desde: DateTime(n.year, n.month, n.day), tipo: 'Pausa de descanso');
    if (mounted) setState(() => _pausas = l);
  }

  /// Crea varias pausas de una vez: cada [cadaMin] minutos durante [horas].
  Future<void> _plan(int cadaMin, int horas) async {
    final inicio = DateTime.now();
    var t = inicio.add(Duration(minutes: cadaMin));
    var n = 0;
    while (t.isBefore(inicio.add(Duration(hours: horas))) && n < 8) {
      await _repo.guardar(ActividadAgenda(
        usuarioId: Sesion.id,
        titulo: 'Pausa activa ${n + 1}',
        descripcion: 'Levántate, toma agua y respira 1 minuto.',
        tipo: 'Pausa de descanso',
        fechaEvento: t,
        hora: hora(t),
        prioridad: 'Media',
      ));
      t = t.add(Duration(minutes: cadaMin));
      n++;
    }
    await NotificationService.instancia.revisar();
    if (mounted) snack(context, '$n pausas programadas');
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final l = _pausas;
    return Scaffold(
      appBar: barra(context, 'Recordatorios de descanso'),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            const Text('Estudia mejor con pausas', style: T.subtitulo),
            const SizedBox(height: 4),
            const Text('Elige un plan y Calmora te recordará descansar.', style: T.cuerpo),
            const SizedBox(height: 14),
            FilaOpcion(
                icono: Icons.timer_outlined,
                titulo: 'Pomodoro',
                subtitulo: 'Una pausa cada 30 min durante las próximas 2 h',
                color: C.cian,
                onTap: () => _plan(30, 2)),
            FilaOpcion(
                icono: Icons.menu_book_rounded,
                titulo: 'Bloques de estudio',
                subtitulo: 'Una pausa cada 50 min durante las próximas 4 h',
                color: C.morado,
                onTap: () => _plan(50, 4)),
            FilaOpcion(
                icono: Icons.edit_calendar_outlined,
                titulo: 'Personalizada',
                subtitulo: 'Elige tú el día y la hora',
                color: C.turquesa,
                onTap: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const AgendaFormScreen(tipoInicial: 'Pausa de descanso')));
                  await _cargar();
                }),
            const SizedBox(height: 14),
            const Text('Próximas pausas', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (l == null)
              const Skeleton(alto: 60, radio: 18)
            else if (l.isEmpty)
              const Aviso('No tienes pausas programadas.', icono: Icons.info_outline_rounded,
                  color: C.texto2)
            else
              for (final p in l)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Tarjeta(
                    radio: 16,
                    padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                    child: Row(children: [
                      Icon(
                          p.completado
                              ? Icons.check_circle_rounded
                              : Icons.self_improvement_rounded,
                          color: p.completado ? C.verde : C.turquesa),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${p.titulo} · ${fechaGrupo(p.fechaEvento)} ${p.hora}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      IconButton(
                        tooltip: 'Eliminar',
                        icon: const Icon(Icons.delete_outline_rounded, color: C.rojo, size: 20),
                        onPressed: () async {
                          await _repo.eliminar(p.id!);
                          await _cargar();
                        },
                      ),
                    ]),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
