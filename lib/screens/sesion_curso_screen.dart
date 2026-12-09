import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'herramientas.dart';

/// Sesión de calma (respiración + vibración) con cuenta regresiva de 5 minutos.
class SesionCursoScreen extends StatefulWidget {
  final int? sesionId;
  const SesionCursoScreen({super.key, this.sesionId});

  @override
  State<SesionCursoScreen> createState() => _SesionCursoScreenState();
}

class _SesionCursoScreenState extends State<SesionCursoScreen> {
  static const _duracion = 5 * 60;
  Timer? _timer;
  int _restante = _duracion;
  bool _pausado = false;
  int _cada = 6; // vibra cada N segundos según el ritmo guardado

  @override
  void initState() {
    super.initState();
    DatabaseHelper.instancia.obtenerPulsera(Sesion.id).then((p) {
      _cada = switch (p.ritmo) { 'Fuerte' => 3, 'Media' => 4, _ => 6 };
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_pausado) return;
      setState(() => _restante--);
      if (_restante % _cada == 0) HapticFeedback.mediumImpact();
      if (_restante <= 0) _finalizar();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _finalizar() async {
    _timer?.cancel();
    final usados = _duracion - _restante.clamp(0, _duracion);
    if (widget.sesionId != null) {
      await DatabaseHelper.instancia
          .actualizarSesion(widget.sesionId!, {'duracion_seg': usados});
    }
    if (mounted) terminarHerramienta(context, widget.sesionId, usados);
  }

  Widget _boton(IconData icono, String texto, Color color, VoidCallback onTap) =>
      Column(children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: alfa(color, .15),
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icono, color: color, size: 32),
          ),
        ),
        const SizedBox(height: 8),
        Text(texto, style: T.pequeno),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Sesión en curso'),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Column(children: [
            const Spacer(),
            AnilloProgreso(
              valor: _restante / _duracion,
              tamano: 270,
              grosor: 14,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.spa_outlined, color: C.cian, size: 36),
                const SizedBox(height: 6),
                Text(mmss(_restante.clamp(0, _duracion)),
                    style: T.titulo.copyWith(fontSize: 48)),
                const Text('min', style: TextStyle(color: C.texto2, fontSize: 16)),
              ]),
            ),
            const SizedBox(height: 28),
            const Text('Sesión de calma', style: T.subtitulo),
            const Text('Respiración + Vibración', style: T.cuerpo),
            const Spacer(),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _boton(_pausado ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  _pausado ? 'Reanudar' : 'Pausar', C.cian,
                  () => setState(() => _pausado = !_pausado)),
              _boton(Icons.stop_rounded, 'Finalizar', C.texto2, _finalizar),
            ]),
            const SizedBox(height: 40),
          ]),
        ),
      ),
    );
  }
}
