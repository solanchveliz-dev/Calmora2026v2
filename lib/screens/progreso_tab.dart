import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/comunes.dart';
import 'estadisticas_screen.dart';
import 'historial_screen.dart';
import 'progreso_screen.dart';

/// Pestaña Progreso: progreso semanal/mensual/anual, historial (CRUD de
/// mediciones y sesiones) y estadísticas de bienestar.
class ProgresoTab extends StatefulWidget {
  const ProgresoTab({super.key});

  @override
  State<ProgresoTab> createState() => _ProgresoTabState();
}

class _ProgresoTabState extends State<ProgresoTab> {
  int _vista = 0;

  @override
  Widget build(BuildContext context) {
    return Fondo(
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected) ? C.cian : C.tarjeta),
                  foregroundColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected) ? C.fondo : C.texto2),
                  side: const WidgetStatePropertyAll(BorderSide(color: C.borde)),
                ),
                segments: const [
                  ButtonSegment(value: 0, label: Text('Progreso')),
                  ButtonSegment(value: 1, label: Text('Historial')),
                  ButtonSegment(value: 2, label: Text('Estadísticas')),
                ],
                selected: {_vista},
                onSelectionChanged: (s) => setState(() => _vista = s.first),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(index: _vista, children: const [
              ProgresoScreen(),
              HistorialScreen(),
              EstadisticasScreen(),
            ]),
          ),
        ]),
      ),
    );
  }
}
