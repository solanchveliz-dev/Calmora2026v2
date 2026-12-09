import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/bienestar.dart';
import '../services/notification_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'notificaciones_screen.dart';

/// Centro de notificaciones: alertas de estrés, agenda y pausas.
/// READ, UPDATE (marcar leída) y DELETE sobre la tabla notificaciones.
class CentroNotificacionesScreen extends StatefulWidget {
  const CentroNotificacionesScreen({super.key});

  @override
  State<CentroNotificacionesScreen> createState() => _CentroNotificacionesScreenState();
}

class _CentroNotificacionesScreenState extends State<CentroNotificacionesScreen> {
  final _db = DatabaseHelper.instancia;
  List<Notificacion>? _lista;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    await NotificationService.instancia.revisar();
    final l = await _db.listarNotificaciones(Sesion.id);
    if (mounted) setState(() => _lista = l);
  }

  Future<void> _leer(Notificacion n) async {
    if (!n.leida) await _db.marcarLeida(n.id!);
    await NotificationService.instancia.actualizarContador();
    await _cargar();
  }

  Future<void> _todasLeidas() async {
    await _db.marcarTodasLeidas(Sesion.id);
    await NotificationService.instancia.actualizarContador();
    await _cargar();
  }

  Future<void> _eliminar(Notificacion n) async {
    await _db.eliminarNotificacion(n.id!);
    await NotificationService.instancia.actualizarContador();
    await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final l = _lista;
    return Scaffold(
      appBar: barra(context, 'Notificaciones', acciones: [
        IconButton(
          tooltip: 'Marcar todas como leídas',
          onPressed: (l?.any((n) => !n.leida) ?? false) ? _todasLeidas : null,
          icon: const Icon(Icons.done_all_rounded),
        ),
        IconButton(
          tooltip: 'Configurar',
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const NotificacionesScreen())),
          icon: const Icon(Icons.tune_rounded),
        ),
      ]),
      body: Fondo(
        child: l == null
            ? const ListaSkeleton()
            : l.isEmpty
                ? const Center(
                    child: EstadoVacio(
                      icono: Icons.notifications_none_rounded,
                      titulo: 'Todo en calma',
                      mensaje: 'Aquí verás alertas de estrés, recordatorios de pausas y '
                          'tus próximas actividades.',
                    ),
                  )
                : RefreshIndicator.adaptive(
                    onRefresh: _cargar,
                    color: C.cian,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                      itemCount: l.length,
                      itemBuilder: (_, i) {
                        final n = l[i];
                        final (icono, color) = switch (n.tipo) {
                          'alerta' => (Icons.warning_amber_rounded, C.rosa),
                          'agenda' => (Icons.event_note_rounded, C.amarillo),
                          'recordatorio' => (Icons.self_improvement_rounded, C.turquesa),
                          'consejo' => (Icons.lightbulb_outline_rounded, C.cian),
                          _ => (Icons.info_outline_rounded, C.texto2),
                        };
                        return Dismissible(
                          key: ValueKey('n${n.id}'),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => _eliminar(n),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                                color: alfa(C.rojo, .85),
                                borderRadius: BorderRadius.circular(18)),
                            child: const Icon(Icons.delete_outline_rounded),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Tarjeta(
                              radio: 18,
                              onTap: () => _leer(n),
                              borde: n.leida ? null : alfa(color, .5),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                IconoCaja(icono, color: color, tamano: 40),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(n.titulo,
                                            style: TextStyle(
                                                fontWeight:
                                                    n.leida ? FontWeight.w500 : FontWeight.w700)),
                                        if (n.mensaje.isNotEmpty)
                                          Text(n.mensaje, style: T.pequeno),
                                        const SizedBox(height: 4),
                                        Text(tiempoRelativo(n.fecha),
                                            style: const TextStyle(
                                                color: C.texto3, fontSize: 11.5)),
                                      ]),
                                ),
                                if (!n.leida)
                                  Container(
                                    width: 9,
                                    height: 9,
                                    margin: const EdgeInsets.only(top: 6),
                                    decoration:
                                        BoxDecoration(shape: BoxShape.circle, color: color),
                                  ),
                              ]),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
