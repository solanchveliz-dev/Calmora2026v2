import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// READ / UPDATE: tipos de apoyo que se muestran al detectar estrés.
class PreferenciasApoyoScreen extends StatefulWidget {
  const PreferenciasApoyoScreen({super.key});

  @override
  State<PreferenciasApoyoScreen> createState() => _PreferenciasApoyoScreenState();
}

class _PreferenciasApoyoScreenState extends State<PreferenciasApoyoScreen> {
  final _db = DatabaseHelper.instancia;
  Preferencias? _p;

  static const _opciones = [
    ('musica', 'Música relajante', Icons.music_note_rounded, C.morado),
    ('respiracion', 'Ejercicios de respiración', Icons.air_rounded, C.cian),
    ('videos', 'Videos y consejos', Icons.play_circle_outline_rounded, C.azul),
    ('vibracion', 'Vibración en la pulsera', Icons.vibration_rounded, C.rosa),
  ];

  @override
  void initState() {
    super.initState();
    _db.obtenerPreferencias(Sesion.id).then((p) => setState(() => _p = p));
  }

  Future<void> _cambiar(String clave, bool valor) async {
    final activos = _opciones.where((o) => _p![o.$1]).length;
    if (!valor && activos <= 1) {
      snack(context, 'Debe quedar al menos una opción activa',
          icono: Icons.info_outline_rounded, color: C.amarillo);
      return;
    }
    final nuevo = _p!.con(clave, valor);
    setState(() => _p = nuevo);
    await _db.actualizarPreferencias(nuevo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Preferencias de apoyo'),
      body: Fondo(
        child: _p == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                children: [
                  const Text(
                      'Elige cómo te gustaría recibir apoyo cuando se detecte estrés.',
                      style: T.cuerpo),
                  const SizedBox(height: 18),
                  for (final (clave, titulo, icono, color) in _opciones)
                    FilaOpcion(
                      icono: icono,
                      color: color,
                      titulo: titulo,
                      trailing: Switch.adaptive(
                        value: _p![clave],
                        activeTrackColor: C.cian,
                        onChanged: (v) => _cambiar(clave, v),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
