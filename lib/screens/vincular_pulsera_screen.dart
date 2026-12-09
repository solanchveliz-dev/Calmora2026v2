import 'dart:math';

import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'pulsera_conectada_screen.dart';

/// Vinculación simulada de la pulsera (no hay hardware real).
class VincularPulseraScreen extends StatefulWidget {
  final bool desdeRegistro;
  const VincularPulseraScreen({super.key, this.desdeRegistro = false});

  @override
  State<VincularPulseraScreen> createState() => _VincularPulseraScreenState();
}

class _VincularPulseraScreenState extends State<VincularPulseraScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulso = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat(reverse: true);

  static const _pasos = [
    'Bluetooth activado',
    'Pulsera cerca de tu celular',
    'Pulsera detectada',
    'Lista para vincular',
  ];
  int _marcados = 0;
  bool _buscando = false;
  bool _vinculando = false;

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    setState(() {
      _buscando = true;
      _marcados = 0;
    });
    for (var i = 1; i <= _pasos.length; i++) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() => _marcados = i);
    }
    setState(() => _buscando = false);
  }

  Future<void> _vincular() async {
    setState(() => _vinculando = true);
    final db = DatabaseHelper.instancia;
    final p = await db.obtenerPulsera(Sesion.id);
    await db.actualizarPulsera(p.copyWith(
      conectada: true,
      bateria: 60 + Random().nextInt(41),
      ultimaSync: DateTime.now(),
    ));
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const PulseraConectadaScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final listo = _marcados == _pasos.length;
    return Scaffold(
      appBar: barra(context, 'Vincular pulsera', acciones: [
        if (widget.desdeRegistro)
          TextButton(
            onPressed: () =>
                Navigator.pushNamedAndRemoveUntil(context, '/inicio', (_) => false),
            child: const Text('Omitir', style: TextStyle(color: C.texto2)),
          ),
      ]),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(children: [
              const Icon(Icons.bluetooth_rounded, color: C.cian, size: 30),
              const SizedBox(height: 8),
              const Text('Vincula tu pulsera', style: T.titulo),
              const SizedBox(height: 4),
              const Text('Conecta tu pulsera Calmora por Bluetooth',
                  style: T.cuerpo, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              ScaleTransition(
                scale: Tween(begin: .94, end: 1.04)
                    .animate(CurvedAnimation(parent: _pulso, curve: Curves.easeInOut)),
                child: const PulseraIlustracion(tamano: 190),
              ),
              const Text('Calmora Band', style: T.subtitulo),
              const SizedBox(height: 14),
              Tarjeta(
                child: Column(children: [
                  for (var i = 0; i < _pasos.length; i++)
                    ItemCheck(_pasos[i], activo: i < _marcados),
                ]),
              ),
              const Spacer(),
              BotonPildora(
                texto: listo ? 'Vincular ahora' : 'Buscar dispositivo',
                icono: listo ? Icons.link_rounded : Icons.search_rounded,
                cargando: _buscando || _vinculando,
                onPressed: listo ? _vincular : _buscar,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
