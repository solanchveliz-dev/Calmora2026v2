import 'dart:async';

import 'package:flutter/material.dart';

import '../services/bracelet_simulation_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'alerta_estres_screen.dart';
import 'resultado_screen.dart';

/// CREATE: medición simulada del nivel de estrés.
class MedicionScreen extends StatefulWidget {
  const MedicionScreen({super.key});

  @override
  State<MedicionScreen> createState() => _MedicionScreenState();
}

class _MedicionScreenState extends State<MedicionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _latido = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
    ..repeat(reverse: true);
  Timer? _timer;
  int _progreso = 0;

  @override
  void initState() {
    super.initState();
    // 0 → 100 % en unos 4 segundos.
    _timer = Timer.periodic(const Duration(milliseconds: 40), (t) {
      setState(() => _progreso++);
      if (_progreso >= 100) {
        t.cancel();
        _terminar();
      }
    });
  }

  /// La pulsera es simulada: el nivel se genera con Random, se guarda en
  /// SQLite (y se sincroniza) y se compara con el umbral de alerta.
  Future<void> _terminar() async {
    final r = await BraceletSimulationService.instancia.medir();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => r.alerta
            ? AlertaEstresScreen(registro: r.registro)
            : ResultadoScreen(registro: r.registro),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _latido.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Medición de estrés'),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
            child: Column(children: [
              const Spacer(),
              ScaleTransition(
                scale: Tween(begin: .95, end: 1.05)
                    .animate(CurvedAnimation(parent: _latido, curve: Curves.easeInOut)),
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: C.cian, width: 4),
                    boxShadow: [BoxShadow(color: alfa(C.cian, .35), blurRadius: 40)],
                  ),
                  child: const Icon(Icons.monitor_heart_outlined, size: 90, color: C.cian),
                ),
              ),
              const SizedBox(height: 36),
              const Text('Analizando tu nivel\nde estrés...',
                  textAlign: TextAlign.center, style: T.titulo),
              const SizedBox(height: 26),
              Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: _progreso / 100,
                      minHeight: 10,
                      color: C.cian,
                      backgroundColor: C.borde,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 48,
                  child: Text('$_progreso %',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ]),
              const Spacer(),
              const Tarjeta(
                child: Row(children: [
                  IconoCaja(Icons.favorite_border_rounded, color: C.rosa),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                        'Mantén la pulsera puesta y permanece en calma.\n'
                        'Dato simulado: Calmora Band aún no es un dispositivo real.',
                        style: T.cuerpo),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
