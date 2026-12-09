import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// UPDATE: preferencias de notificaciones.
class NotificacionesScreen extends StatefulWidget {
  const NotificacionesScreen({super.key});

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  final _db = DatabaseHelper.instancia;
  Preferencias? _p;

  static const _tipos = [
    ('notif_alertas', 'Alertas de estrés', Icons.notifications_active_outlined),
    ('notif_recordatorios', 'Recordatorios de calma', Icons.event_note_outlined),
    ('notif_consejos', 'Consejos y bienestar', Icons.lightbulb_outline_rounded),
    ('notif_novedades', 'Novedades de la app', Icons.campaign_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _db.obtenerPreferencias(Sesion.id).then((p) => setState(() => _p = p));
  }

  Future<void> _set(String clave, bool v) async {
    final nuevo = _p!.con(clave, v);
    setState(() => _p = nuevo);
    await _db.actualizarPreferencias(nuevo);
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final general = p?['notif_general'] ?? false;
    return Scaffold(
      appBar: barra(context, 'Notificaciones'),
      body: Fondo(
        child: p == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                children: [
                  Tarjeta(
                    child: Row(children: [
                      const Expanded(
                        child: Text('Recibir notificaciones',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      ),
                      Switch.adaptive(
                        value: general,
                        activeTrackColor: C.cian,
                        onChanged: (v) => _set('notif_general', v),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: general ? 1 : .45,
                    child: Tarjeta(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(children: [
                        for (final (clave, titulo, icono) in _tipos)
                          CheckboxListTile(
                            value: p[clave],
                            onChanged: general ? (v) => _set(clave, v ?? false) : null,
                            secondary: Icon(icono, color: C.texto2),
                            title: Text(titulo),
                            controlAffinity: ListTileControlAffinity.trailing,
                          ),
                      ]),
                    ),
                  ),
                  if (!general)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text('Activa las notificaciones para elegir qué recibir.',
                          textAlign: TextAlign.center, style: T.pequeno),
                    ),
                ],
              ),
      ),
    );
  }
}
