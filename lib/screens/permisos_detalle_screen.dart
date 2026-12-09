import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// UPDATE: permisos guardados en preferencias.perm_*.
class PermisosDetalleScreen extends StatefulWidget {
  const PermisosDetalleScreen({super.key});

  @override
  State<PermisosDetalleScreen> createState() => _PermisosDetalleScreenState();
}

class _PermisosDetalleScreenState extends State<PermisosDetalleScreen> {
  final _db = DatabaseHelper.instancia;
  Preferencias? _p;

  static const _permisos = [
    ('perm_actividad', 'Actividad física', 'Lectura de datos de la pulsera',
        Icons.favorite_border_rounded, C.rosa),
    ('perm_notificaciones', 'Notificaciones', 'Enviar alertas y recordatorios',
        Icons.notifications_none_rounded, C.morado),
    ('perm_bluetooth', 'Bluetooth', 'Conectar y gestionar tu pulsera',
        Icons.bluetooth_rounded, C.azul),
  ];

  @override
  void initState() {
    super.initState();
    _db.obtenerPreferencias(Sesion.id).then((p) => setState(() => _p = p));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Permisos de la app'),
      body: Fondo(
        child: _p == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                children: [
                  const Text('Calmora necesita ciertos permisos para funcionar correctamente.',
                      style: T.cuerpo),
                  const SizedBox(height: 18),
                  for (final (clave, titulo, desc, icono, color) in _permisos)
                    FilaOpcion(
                      icono: icono,
                      color: color,
                      titulo: titulo,
                      subtitulo: desc,
                      trailing: Switch.adaptive(
                        value: _p![clave],
                        activeTrackColor: C.cian,
                        onChanged: (v) async {
                          final nuevo = _p!.con(clave, v);
                          setState(() => _p = nuevo);
                          await _db.actualizarPreferencias(nuevo);
                        },
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
