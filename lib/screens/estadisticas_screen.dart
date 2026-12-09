import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/bienestar.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';

/// Estadísticas de bienestar (últimos 30 días) con consultas SQL:
/// GROUP BY estado, GROUP BY tipo de sesión, AVG de ánimo antes/después,
/// GROUP BY emoción y resumen de la agenda.
class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  final _db = DatabaseHelper.instancia;
  Map<String, int> _estados = {};
  List<Map<String, Object?>> _sesiones = [];
  Map<String, int> _emociones = {};
  ({int total, int hechas}) _agenda = (total: 0, hechas: 0);
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    Sesion.cambios.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    Sesion.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    if (!Sesion.activa) return;
    final n = DateTime.now();
    final hasta = DateTime(n.year, n.month, n.day).add(const Duration(days: 1));
    final desde = hasta.subtract(const Duration(days: 30));
    final estados = await _db.conteoPorEstado(Sesion.id, desde, hasta);
    final ses = await _db.estadisticasSesiones(Sesion.id, desde, hasta);
    final emo = await _db.conteoEmociones(Sesion.id, desde, hasta);
    final ag = await _db.resumenAgenda(Sesion.id, desde, hasta);
    if (!mounted) return;
    setState(() {
      _estados = estados;
      _sesiones = ses;
      _emociones = emo;
      _agenda = ag;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Estadísticas de bienestar')),
      body: _cargando
          ? const ListaSkeleton(cantidad: 4, alto: 120)
          : RefreshIndicator.adaptive(
              onRefresh: _cargar,
              color: C.cian,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
                children: [
                  const Text('Últimos 30 días', style: T.pequeno),
                  const SizedBox(height: 10),
                  _seccion('Mediciones por estado (simuladas)', Icons.monitor_heart_outlined,
                      _estados.isEmpty
                          ? const Text('Aún no hay mediciones.', style: T.cuerpo)
                          : _barras({
                              for (final e in ['Tranquilo', 'Moderado', 'Alto'])
                                e: (_estados[e] ?? 0).toDouble()
                            }, colores: {for (final e in ['Tranquilo', 'Moderado', 'Alto']) e: C.estado(e)})),
                  _seccion(
                    'Sesiones de calma',
                    Icons.self_improvement_rounded,
                    _sesiones.isEmpty
                        ? const Text('Aún no hay sesiones.', style: T.cuerpo)
                        : Column(children: [
                            for (final s in _sesiones) _filaSesion(s),
                          ]),
                  ),
                  _seccion(
                    'Emociones del diario',
                    Icons.book_outlined,
                    _emociones.isEmpty
                        ? const Text('Aún no hay registros en tu diario.', style: T.cuerpo)
                        : _barras({
                            for (final e in _emociones.entries)
                              '${emojisEmocion[e.key] ?? ''} ${e.key}': e.value.toDouble()
                          }),
                  ),
                  _seccion(
                    'Agenda académica',
                    Icons.event_note_rounded,
                    Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${_agenda.hechas} de ${_agenda.total}',
                              style: T.subtitulo.copyWith(color: C.cian)),
                          const Text('actividades completadas', style: T.pequeno),
                        ]),
                      ),
                      SizedBox(
                        width: 60,
                        height: 60,
                        child: CircularProgressIndicator(
                          value: _agenda.total == 0 ? 0 : _agenda.hechas / _agenda.total,
                          strokeWidth: 7,
                          color: C.cian,
                          backgroundColor: C.borde,
                        ),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _filaSesion(Map<String, Object?> s) {
    final antes = (s['antes'] as num?)?.toDouble();
    final despues = (s['despues'] as num?)?.toDouble();
    final dif = antes != null && despues != null ? despues - antes : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s['tipo']}', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('${s['n']} sesiones · ${s['minutos'] ?? 0} min', style: T.pequeno),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(
              antes == null
                  ? '—'
                  : 'Ánimo ${antes.toStringAsFixed(1)} → ${despues?.toStringAsFixed(1) ?? '—'}',
              style: T.pequeno),
          if (dif != null)
            Text(dif >= 0 ? '+${dif.toStringAsFixed(1)}' : dif.toStringAsFixed(1),
                style: TextStyle(
                    color: dif > 0 ? C.verde : (dif < 0 ? C.amarillo : C.texto2),
                    fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }

  Widget _seccion(String titulo, IconData icono, Widget contenido) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Tarjeta(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icono, color: C.cian, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 12),
            contenido,
          ]),
        ),
      );

  Widget _barras(Map<String, double> datos, {Map<String, Color>? colores}) {
    final max = datos.values.fold<double>(0, (a, b) => b > a ? b : a);
    return Column(children: [
      for (final e in datos.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            SizedBox(width: 110, child: Text(e.key, style: T.pequeno)),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: max == 0 ? 0 : e.value / max,
                  minHeight: 10,
                  color: colores?[e.key] ?? C.morado,
                  backgroundColor: C.borde,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
                width: 28,
                child: Text('${e.value.round()}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
        ),
    ]);
  }
}
