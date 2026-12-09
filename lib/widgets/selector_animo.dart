import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'dibujos.dart';

const etiquetasAnimo = ['Muy mal', 'Mal', 'Regular', 'Bien', 'Muy bien'];
const coloresAnimo = [C.rojo, Color(0xFFFB923C), C.amarillo, C.cian, C.verde];

/// 5 caritas seleccionables + slider sincronizado.
class SelectorAnimo extends StatelessWidget {
  final int valor; // 1..5
  final ValueChanged<int> onCambio;
  const SelectorAnimo({super.key, required this.valor, required this.onCambio});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(5, (i) {
          final sel = valor == i + 1;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onCambio(i + 1);
            },
            child: Column(children: [
              AnimatedScale(
                scale: sel ? 1.25 : 1,
                duration: const Duration(milliseconds: 200),
                child: Carita(
                  animo: i + 1,
                  tamano: 44,
                  color: sel ? C.fondo : C.texto2,
                  relleno: sel ? coloresAnimo[i] : null,
                ),
              ),
              const SizedBox(height: 10),
              Text(etiquetasAnimo[i],
                  style: TextStyle(
                      fontSize: 11.5,
                      color: sel ? coloresAnimo[i] : C.texto3,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
            ]),
          );
        }),
      ),
      const SizedBox(height: 24),
      Text('Nivel de bienestar $valor/5',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      Slider.adaptive(
        value: valor.toDouble(),
        min: 1,
        max: 5,
        divisions: 4,
        activeColor: coloresAnimo[valor - 1],
        onChanged: (v) => onCambio(v.round()),
      ),
    ]);
  }
}
