import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'historial_screen.dart' show Segmentos;

/// READ: resumen con AVG, COUNT y GROUP BY sobre registros y sesiones.
class ProgresoScreen extends StatefulWidget {
  /// true cuando se abre desde el Perfil (muestra la flecha para volver).
  final bool atras;
  const ProgresoScreen({super.key, this.atras = false});

  @override
  State<ProgresoScreen> createState() => _ProgresoScreenState();
}

class _ProgresoScreenState extends State<ProgresoScreen> {
  final _db = DatabaseHelper.instancia;
  int _periodo = 0; // 0 semana, 1 mes, 2 año
  double? _promedio;
  double? _anterior;
  int _sesiones = 0;
  List<double?> _serie = [];
  List<String> _etiquetas = [];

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
    final hoy = DateTime(n.year, n.month, n.day);
    final hasta = hoy.add(const Duration(days: 1));
    late DateTime desde, desdeAnt;
    final serie = <double?>[];
    final etiquetas = <String>[];

    if (_periodo == 2) {
      desde = DateTime(n.year, n.month - 11, 1);
      desdeAnt = DateTime(n.year - 1, n.month - 11, 1);
      final porMes = await _db.promedioPorMes(Sesion.id, desde, hasta);
      for (var i = 0; i < 12; i++) {
        final m = DateTime(desde.year, desde.month + i);
        serie.add(porMes['${m.year}-${dosDig(m.month)}']);
        etiquetas.add(mesesCortos[m.month - 1]);
      }
    } else {
      final dias = _periodo == 0 ? 7 : 30;
      desde = hoy.subtract(Duration(days: dias - 1));
      desdeAnt = desde.subtract(Duration(days: dias));
      final porDia = await _db.promedioPorDia(Sesion.id, desde, hasta);
      for (var i = 0; i < dias; i++) {
        final d = desde.add(Duration(days: i));
        serie.add(porDia['${d.year}-${dosDig(d.month)}-${dosDig(d.day)}']);
        etiquetas.add(_periodo == 0 ? diasCortos[d.weekday - 1] : '${d.day}');
      }
    }
    final prom = await _db.promedioNivel(Sesion.id, desde, hasta);
    final ant = await _db.promedioNivel(Sesion.id, desdeAnt, desde);
    final ses = await _db.contarSesiones(Sesion.id, desde, hasta);
    if (!mounted) return;
    setState(() {
      _promedio = prom;
      _anterior = ant;
      _sesiones = ses;
      _serie = serie;
      _etiquetas = etiquetas;
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = _promedio == null
        ? 'Sin datos'
        : switch (estadoDeNivel(_promedio!.round())) {
            'Tranquilo' => 'Bajo',
            final e => e,
          };
    final cambio = (_promedio != null && _anterior != null && _anterior! > 0)
        ? (_promedio! - _anterior!) / _anterior! * 100
        : null;
    final nombrePeriodo = ['semana', 'mes', 'año'][_periodo];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.atras
          ? barra(context, 'Tu progreso')
          : AppBar(title: const Text('Tu progreso')),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 30),
        children: [
          Segmentos(
            opciones: const ['Semana', 'Mes', 'Año'],
            seleccionado: _periodo,
            onCambio: (i) {
              setState(() => _periodo = i);
              _cargar();
            },
          ),
          const SizedBox(height: 14),
          Tarjeta(
            degradado: LinearGradient(
                colors: [alfa(C.turquesa, .35), alfa(C.cian, .12)]),
            child: Row(children: [
              Carita(
                  animo: animoDeEstado(estado),
                  tamano: 54,
                  color: _promedio == null ? C.texto2 : C.estado(estado)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Nivel de estrés promedio', style: TextStyle(color: C.lila)),
                  Text(estado, style: T.titulo.copyWith(fontSize: 28)),
                  if (_promedio != null)
                    Text('${_promedio!.toStringAsFixed(1)} / 100', style: T.pequeno),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Tarjeta(
            child: _serie.where((v) => v != null).isEmpty
                ? const SizedBox(
                    height: 120, child: Center(child: Text('Sin datos', style: T.cuerpo)))
                : GraficoLinea(
                    key: ValueKey(_periodo), valores: _serie, etiquetas: _etiquetas),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Tarjeta(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.bolt_rounded, color: C.amarillo, size: 28),
                  const SizedBox(height: 6),
                  Text('$_sesiones', style: T.titulo.copyWith(fontSize: 30)),
                  const Text('Sesiones realizadas', style: T.pequeno),
                ]),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Tarjeta(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(
                    cambio == null || cambio <= 0
                        ? Icons.south_rounded
                        : Icons.north_rounded,
                    color: cambio == null || cambio <= 0 ? C.verde : C.rojo,
                    size: 28,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cambio == null
                        ? '—'
                        : '${cambio > 0 ? '+' : ''}${cambio.round()} %',
                    style: T.titulo.copyWith(
                        fontSize: 30,
                        color: cambio == null || cambio <= 0 ? C.verde : C.rojo),
                  ),
                  Text('Nivel de estrés (vs. $nombrePeriodo anterior)', style: T.pequeno),
                ]),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
