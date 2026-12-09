import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'vincular_pulsera_screen.dart';

/// Confirmación de pulsera conectada (READ / UPDATE).
class PulseraConectadaScreen extends StatefulWidget {
  const PulseraConectadaScreen({super.key});

  @override
  State<PulseraConectadaScreen> createState() => _PulseraConectadaScreenState();
}

class _PulseraConectadaScreenState extends State<PulseraConectadaScreen> {
  final _db = DatabaseHelper.instancia;
  Pulsera? _p;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final p = await _db.obtenerPulsera(Sesion.id);
    if (mounted) setState(() => _p = p);
  }

  void _irVincular() => Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (_) => const VincularPulseraScreen()));

  Future<void> _desvincular() async {
    await _db.actualizarPulsera(_p!.copyWith(conectada: false));
    if (!mounted) return;
    snack(context, 'Pulsera desvinculada', icono: Icons.link_off_rounded);
    _irVincular();
  }

  Future<void> _olvidar() async {
    final ok = await confirmar(context,
        titulo: 'Olvidar dispositivo',
        mensaje: 'Se borrará la configuración de la pulsera (intensidad, ritmo y batería).',
        aceptar: 'Olvidar');
    if (!ok) return;
    await _db.restablecerPulsera(Sesion.id);
    if (!mounted) return;
    snack(context, 'Dispositivo olvidado', icono: Icons.delete_outline_rounded);
    _irVincular();
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Scaffold(
      appBar: barra(context, ''),
      body: Fondo(
        child: p == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.elasticOut,
                      builder: (_, v, child) => Transform.scale(scale: v, child: child),
                      child: const IconoHalo(Icons.check_rounded, tamano: 76),
                    ),
                    const SizedBox(height: 14),
                    const Text('Pulsera conectada', style: T.titulo),
                    const PulseraIlustracion(tamano: 170),
                    TarjetaPulsera(pulsera: p),
                    const SizedBox(height: 12),
                    FilaOpcion(
                        icono: Icons.link_off_rounded,
                        titulo: 'Desvincular pulsera',
                        onTap: _desvincular),
                    FilaOpcion(
                        icono: Icons.delete_outline_rounded,
                        color: C.rojo,
                        titulo: 'Olvidar dispositivo',
                        onTap: _olvidar,
                        trailing: const SizedBox.shrink()),
                    const Spacer(),
                    BotonPildora(
                      texto: 'Ir al inicio',
                      onPressed: () =>
                          Navigator.pushNamedAndRemoveUntil(context, '/inicio', (_) => false),
                    ),
                  ]),
                ),
              ),
      ),
    );
  }
}

/// Tarjeta con nombre, estado y barra de batería.
class TarjetaPulsera extends StatelessWidget {
  final Pulsera pulsera;
  final VoidCallback? onTap;
  const TarjetaPulsera({super.key, required this.pulsera, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = pulsera;
    final colorBat = p.bateria > 50 ? C.verde : (p.bateria > 20 ? C.amarillo : C.rojo);
    return Tarjeta(
      onTap: onTap,
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 2),
            Text(p.conectada ? 'Conectada' : 'Desconectada',
                style: TextStyle(color: p.conectada ? C.verde : C.texto3, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              Container(
                width: 46,
                height: 20,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                    border: Border.all(color: C.texto3),
                    borderRadius: BorderRadius.circular(5)),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (p.bateria / 100).clamp(.05, 1),
                    child: Container(
                        decoration: BoxDecoration(
                            color: colorBat, borderRadius: BorderRadius.circular(3))),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${p.bateria} %', style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ]),
        ),
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.conectada ? C.verde : C.texto3,
            boxShadow: p.conectada
                ? [BoxShadow(color: alfa(C.verde, .6), blurRadius: 10)]
                : null,
          ),
        ),
      ]),
    );
  }
}
