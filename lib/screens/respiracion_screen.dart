import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'herramientas.dart';

/// Respiración guiada con la técnica 4-7-8.
class RespiracionScreen extends StatefulWidget {
  final int? sesionId;
  const RespiracionScreen({super.key, this.sesionId});

  @override
  State<RespiracionScreen> createState() => _RespiracionScreenState();
}

class _RespiracionScreenState extends State<RespiracionScreen> {
  static const _fases = [('Inhala', 4), ('Mantén', 7), ('Exhala', 8)];

  Timer? _timer;
  int _fase = 0;
  int _seg = 0; // segundos transcurridos en la fase
  int _ciclos = 0;
  int _total = 0;
  bool _pausado = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (_pausado) return;
    setState(() {
      _total++;
      _seg++;
      if (_seg >= _fases[_fase].$2) {
        _seg = 0;
        _fase = (_fase + 1) % _fases.length;
        if (_fase == 0) _ciclos++;
        HapticFeedback.selectionClick();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _finalizar() {
    _timer?.cancel();
    terminarHerramienta(context, widget.sesionId, _total);
  }

  @override
  Widget build(BuildContext context) {
    final (nombre, duracion) = _fases[_fase];
    final restante = duracion - _seg;
    // Crece al inhalar, se mantiene grande y se encoge al exhalar.
    final escala = switch (_fase) {
      0 => .75 + .25 * ((_seg + 1) / duracion),
      1 => 1.0,
      _ => 1.0 - .25 * ((_seg + 1) / duracion),
    };

    return Scaffold(
      appBar: barra(context, 'Respiración guiada'),
      body: Fondo(
        ondas: true,
        child: SafeArea(
          top: false,
          child: Column(children: [
            const SizedBox(height: 12),
            Text('Ciclo ${_ciclos + 1}  ·  ${mmss(_total)}', style: T.cuerpo),
            const Spacer(),
            Stack(alignment: Alignment.center, children: [
              AnimatedScale(
                scale: escala,
                duration: const Duration(milliseconds: 950),
                curve: Curves.easeInOut,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                        colors: [alfa(C.cian, .28), alfa(C.azul, .05)]),
                  ),
                ),
              ),
              AnilloProgreso(
                valor: (_seg + 1) / duracion,
                tamano: 250,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(nombre, style: T.titulo.copyWith(fontSize: 32)),
                  Text('$restante s',
                      style: const TextStyle(fontSize: 22, color: C.texto2)),
                ]),
              ),
            ]),
            const SizedBox(height: 30),
            GestureDetector(
              onTap: () => setState(() => _pausado = !_pausado),
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: C.cian, width: 2.5),
                ),
                child: Icon(_pausado ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    color: C.cian, size: 36),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Técnica 4-7-8',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const Text('(4 s inhala · 7 s mantiene · 8 s exhala)', style: T.pequeno),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
              child: BotonPildora(
                texto: 'Finalizar',
                icono: Icons.stop_rounded,
                onPressed: _finalizar,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
