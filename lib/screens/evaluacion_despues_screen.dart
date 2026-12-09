import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/selector_animo.dart';
import 'resumen_sesion_screen.dart';

/// UPDATE: cierra la sesión guardando el ánimo "después" y el resultado.
class EvaluacionDespuesScreen extends StatefulWidget {
  final int sesionId;
  final int? duracionSeg;
  const EvaluacionDespuesScreen({super.key, required this.sesionId, this.duracionSeg});

  @override
  State<EvaluacionDespuesScreen> createState() => _EvaluacionDespuesScreenState();
}

class _EvaluacionDespuesScreenState extends State<EvaluacionDespuesScreen> {
  final _db = DatabaseHelper.instancia;
  SesionBienestar? _sesion;
  int _animo = 4;
  final _comentario = TextEditingController();
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _db.obtenerSesion(widget.sesionId).then((s) {
      if (mounted && s != null) {
        setState(() {
          _sesion = s;
          // Empieza igual que "antes": el usuario elige si cambió (no se
          // asume ninguna mejora).
          _animo = s.animoAntes;
        });
      }
    });
  }

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  /// Percepción final según el ánimo elegido (no es una medición).
  String get _nivelDespues =>
      _animo >= 4 ? 'Tranquilo' : (_animo == 3 ? 'Moderado' : 'Alto');

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    final s = _sesion!;
    final comentario = [s.comentario, _comentario.text.trim()]
        .where((t) => t.isNotEmpty)
        .join(' · ');
    await _db.actualizarSesion(widget.sesionId, {
      'animo_despues': _animo,
      'comentario': comentario,
      'nivel_despues': _nivelDespues,
      if (widget.duracionSeg != null) 'duracion_seg': widget.duracionSeg,
    });
    Sesion.avisarCambios();
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => ResumenSesionScreen(sesionId: widget.sesionId)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Evaluación de bienestar', atras: false),
      body: Fondo(
        child: _sesion == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
                children: [
                  const Text('¿Cómo te sientes ahora?',
                      textAlign: TextAlign.center, style: T.titulo),
                  const SizedBox(height: 4),
                  const Text('Después de la sesión',
                      textAlign: TextAlign.center, style: T.cuerpo),
                  const SizedBox(height: 34),
                  SelectorAnimo(valor: _animo, onCambio: (v) => setState(() => _animo = v)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _comentario,
                    maxLines: 4,
                    maxLength: 200,
                    decoration:
                        const InputDecoration(hintText: '(Opcional) ¿Qué te ayudó más?'),
                  ),
                  const SizedBox(height: 20),
                  BotonPildora(
                    texto: 'Guardar resultado',
                    icono: Icons.check_rounded,
                    cargando: _guardando,
                    onPressed: _guardar,
                  ),
                ],
              ),
      ),
    );
  }
}
