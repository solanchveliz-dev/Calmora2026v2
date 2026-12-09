import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import '../widgets/estados.dart';
import '../widgets/selector_animo.dart';

/// Resumen de la sesión: tipo, duración y la diferencia REAL entre la
/// evaluación inicial y la final (sin inventar mejoras).
class ResumenSesionScreen extends StatelessWidget {
  final int sesionId;
  const ResumenSesionScreen({super.key, required this.sesionId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Resumen de sesión', atras: false),
      body: Fondo(
        child: FutureBuilder<SesionBienestar?>(
          future: DatabaseHelper.instancia.obtenerSesion(sesionId),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const ListaSkeleton(cantidad: 3, alto: 110);
            }
            final s = snap.data;
            if (s == null) {
              return const Center(
                  child: EstadoError(mensaje: 'No se encontró la sesión.'));
            }
            final despues = s.animoDespues ?? s.animoAntes;
            final dif = despues - s.animoAntes;
            final (texto, color) = switch (dif) {
              > 0 => ('Tu ánimo subió $dif ${dif == 1 ? 'punto' : 'puntos'}. ¡Bien hecho!', C.verde),
              0 => ('Tu ánimo se mantuvo igual. Tomarte este momento ya cuenta.', C.cian),
              _ => ('Tu ánimo bajó ${-dif} ${dif == -1 ? 'punto' : 'puntos'}. '
                    'Está bien: prueba otra herramienta o habla con alguien de confianza.',
                  C.amarillo),
            };
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 30),
              children: [
                Center(
                  child: Carita(animo: despues, tamano: 80, color: coloresAnimo[despues - 1]),
                ),
                const SizedBox(height: 14),
                Text('Sesión de ${s.tipo.toLowerCase()} completada',
                    textAlign: TextAlign.center, style: T.titulo),
                const SizedBox(height: 4),
                Text('Duración: ${s.duracionTexto}', textAlign: TextAlign.center, style: T.cuerpo),
                const SizedBox(height: 22),
                Tarjeta(
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    _bloque('Antes', s.animoAntes),
                    const Icon(Icons.arrow_forward_rounded, color: C.texto2),
                    _bloque('Después', despues),
                    Column(children: [
                      const Text('Diferencia', style: T.pequeno),
                      const SizedBox(height: 6),
                      Text(dif > 0 ? '+$dif' : '$dif',
                          style: TextStyle(
                              color: color, fontSize: 22, fontWeight: FontWeight.w800)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                Aviso(texto, icono: Icons.insights_rounded, color: color),
                if (s.comentario.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Tarjeta(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Tus notas', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text(s.comentario, style: T.cuerpo),
                    ]),
                  ),
                ],
                const SizedBox(height: 26),
                BotonPildora(
                  texto: 'Ir al inicio',
                  onPressed: () =>
                      Navigator.pushNamedAndRemoveUntil(context, '/inicio', (_) => false),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _bloque(String titulo, int animo) => Column(children: [
        Text(titulo, style: T.pequeno),
        const SizedBox(height: 6),
        Carita(animo: animo, tamano: 34, color: coloresAnimo[animo - 1]),
        const SizedBox(height: 4),
        Text('${etiquetasAnimo[animo - 1]} · $animo/5',
            style: TextStyle(color: coloresAnimo[animo - 1], fontSize: 12)),
      ]);
}
