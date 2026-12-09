import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';

/// Detalle de una medición (READ). Devuelve 'editar' o 'eliminar' al
/// Historial, que es quien hace el UPDATE / DELETE.
class DetalleMedicionScreen extends StatelessWidget {
  final RegistroEstres registro;
  const DetalleMedicionScreen({super.key, required this.registro});

  Future<({double? promDia, int sesionesDespues})> _contexto() async {
    final db = DatabaseHelper.instancia;
    final f = registro.fecha;
    final dia = DateTime(f.year, f.month, f.day);
    final prom = await db.promedioNivel(Sesion.id, dia, dia.add(const Duration(days: 1)));
    final ses = await db.contarSesiones(Sesion.id, f, dia.add(const Duration(days: 1)));
    return (promDia: prom, sesionesDespues: ses);
  }

  @override
  Widget build(BuildContext context) {
    final r = registro;
    final color = C.estado(r.estado);
    return Scaffold(
      appBar: barra(context, 'Detalle de medición'),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 30),
          children: [
            Center(
              child: MedidorSemicircular(
                nivel: r.nivel,
                ancho: 250,
                centro: Carita(animo: animoDeEstado(r.estado), tamano: 56, color: color),
              ),
            ),
            Text(r.estado, textAlign: TextAlign.center, style: T.titulo.copyWith(color: color)),
            Text('${r.nivel} / 100', textAlign: TextAlign.center, style: T.cuerpo),
            const SizedBox(height: 20),
            Tarjeta(
              child: Column(children: [
                _fila(Icons.calendar_today_rounded, 'Fecha', fechaGrupo(r.fecha)),
                _fila(Icons.schedule_rounded, 'Hora', hora(r.fecha)),
                _fila(Icons.notes_rounded, 'Nota', r.nota.isEmpty ? '—' : r.nota),
                _fila(Icons.watch_outlined, 'Origen', 'Pulsera simulada / registro manual'),
              ]),
            ),
            const SizedBox(height: 12),
            FutureBuilder(
              future: _contexto(),
              builder: (_, snap) {
                if (!snap.hasData) return const SizedBox(height: 60);
                final d = snap.data!;
                return Tarjeta(
                  child: Column(children: [
                    _fila(Icons.speed_rounded, 'Promedio de ese día',
                        d.promDia == null ? '—' : '${d.promDia!.round()} / 100'),
                    _fila(Icons.self_improvement_rounded, 'Sesiones de calma después',
                        '${d.sesionesDespues}'),
                  ]),
                );
              },
            ),
            const SizedBox(height: 24),
            BotonPildora(
              texto: 'Editar medición',
              icono: Icons.edit_outlined,
              onPressed: () => Navigator.pop(context, 'editar'),
            ),
            const SizedBox(height: 10),
            BotonContorno(
              texto: 'Eliminar medición',
              icono: Icons.delete_outline_rounded,
              color: C.rojo,
              onPressed: () async {
                final ok = await confirmar(context,
                    titulo: '¿Eliminar medición?',
                    mensaje: 'Se borrará del celular y de tu cuenta en la nube.');
                if (ok && context.mounted) Navigator.pop(context, 'eliminar');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _fila(IconData icono, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icono, size: 18, color: C.texto2),
          const SizedBox(width: 10),
          Expanded(child: Text(k, style: T.cuerpo)),
          Flexible(
            child: Text(v,
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}
