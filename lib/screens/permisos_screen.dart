import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'vincular_pulsera_screen.dart';

/// UPDATE: guarda los permisos iniciales en la tabla preferencias.
class PermisosScreen extends StatefulWidget {
  const PermisosScreen({super.key});

  @override
  State<PermisosScreen> createState() => _PermisosScreenState();
}

class _PermisosScreenState extends State<PermisosScreen> {
  Preferencias? _p;

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instancia
        .obtenerPreferencias(Sesion.id)
        .then((p) => setState(() => _p = p));
  }

  Future<void> _continuar() async {
    await DatabaseHelper.instancia.actualizarPreferencias(_p!);
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => const VincularPulseraScreen(desdeRegistro: true)));
  }

  Widget _permiso(IconData icono, Color color, String titulo, String desc, String clave) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Tarjeta(
          child: Row(children: [
            IconoCaja(icono, color: color, tamano: 46),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 2),
                Text(desc, style: T.pequeno),
              ]),
            ),
            Switch.adaptive(
              value: _p![clave],
              activeTrackColor: C.cian,
              onChanged: (v) => setState(() => _p = _p!.con(clave, v)),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Fondo(
        child: SafeArea(
          child: _p == null
              ? const Center(child: CircularProgressIndicator.adaptive())
              : Padding(
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                  child: Column(children: [
                    const IconoHalo(Icons.health_and_safety_outlined, tamano: 100),
                    const SizedBox(height: 22),
                    const Text('Permisos de la app', style: T.titulo),
                    const SizedBox(height: 8),
                    const Text('Para una mejor experiencia, necesitamos algunos permisos.',
                        textAlign: TextAlign.center, style: T.cuerpo),
                    const SizedBox(height: 28),
                    _permiso(Icons.bluetooth_rounded, C.azul, 'Bluetooth',
                        'Conecta tu pulsera y sincroniza tus datos.', 'perm_bluetooth'),
                    _permiso(Icons.notifications_none_rounded, C.morado, 'Notificaciones',
                        'Recibe alertas y recordatorios de bienestar.', 'perm_notificaciones'),
                    const Spacer(),
                    BotonPildora(texto: 'Continuar', onPressed: _continuar),
                  ]),
                ),
        ),
      ),
    );
  }
}
