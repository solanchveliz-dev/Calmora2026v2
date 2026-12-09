import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'detalle_medicion_screen.dart';

/// Historial: CRUD principal de mediciones (registros_estres) y sesiones.
class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

enum _Periodo { dia, semana, mes }

class _HistorialScreenState extends State<HistorialScreen> {
  final _db = DatabaseHelper.instancia;
  _Periodo _periodo = _Periodo.semana;
  List<RegistroEstres> _registros = [];
  List<SesionBienestar> _sesiones = [];
  List<double?> _serie = [];
  List<String> _etiquetas = [];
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

  DateTime get _hoy {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _cargar() async {
    if (!Sesion.activa) return;
    final hasta = _hoy.add(const Duration(days: 1));
    final desde = switch (_periodo) {
      _Periodo.dia => _hoy,
      _Periodo.semana => _hoy.subtract(const Duration(days: 6)),
      _Periodo.mes => _hoy.subtract(const Duration(days: 29)),
    };
    final regs = await _db.listarRegistros(Sesion.id, desde: desde, hasta: hasta);
    final ses = await _db.listarSesiones(Sesion.id, desde: desde, hasta: hasta);

    List<double?> serie;
    List<String> etiquetas;
    if (_periodo == _Periodo.dia) {
      final ordenados = regs.reversed.toList();
      serie = ordenados.map((r) => r.nivel.toDouble()).toList();
      etiquetas = ordenados.map((r) => hora(r.fecha)).toList();
    } else {
      final porDia = await _db.promedioPorDia(Sesion.id, desde, hasta);
      final dias = _periodo == _Periodo.semana ? 7 : 30;
      serie = [];
      etiquetas = [];
      for (var i = 0; i < dias; i++) {
        final d = desde.add(Duration(days: i));
        final clave = '${d.year}-${dosDig(d.month)}-${dosDig(d.day)}';
        serie.add(porDia[clave]);
        etiquetas.add(_periodo == _Periodo.semana ? diasCortos[d.weekday - 1] : '${d.day}');
      }
    }
    if (!mounted) return;
    setState(() {
      _registros = regs;
      _sesiones = ses;
      _serie = serie;
      _etiquetas = etiquetas;
      _cargando = false;
    });
  }

  // ------------------------------------------------------------ CRUD

  /// INSERT / UPDATE con un diálogo (slider + nota).
  Future<void> _editar([RegistroEstres? r]) async {
    var nivel = (r?.nivel ?? 40).toDouble();
    final nota = TextEditingController(text: r?.nota ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final estado = estadoDeNivel(nivel.round());
          return AlertDialog(
            title: Text(r == null ? 'Nueva medición' : 'Editar medición', style: T.subtitulo),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Carita(animo: animoDeEstado(estado), tamano: 52, color: C.estado(estado)),
              const SizedBox(height: 8),
              Text('${nivel.round()} / 100 · $estado',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: C.estado(estado), fontSize: 16)),
              Slider.adaptive(
                value: nivel,
                min: 0,
                max: 100,
                activeColor: C.estado(estado),
                onChanged: (v) => setD(() => nivel = v),
              ),
              TextField(
                controller: nota,
                maxLength: 80,
                decoration: const InputDecoration(hintText: 'Nota (opcional)'),
              ),
            ]),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancelar', style: TextStyle(color: C.texto2))),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: C.cian, foregroundColor: C.fondo),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
    if (ok == true) {
      final n = nivel.round();
      if (r == null) {
        await _db.insertarRegistro(
            RegistroEstres.nuevo(Sesion.id, n, nota: nota.text.trim().isEmpty
                ? 'Registro manual'
                : nota.text.trim()));
      } else {
        await _db.actualizarRegistro(RegistroEstres(
          id: r.id,
          usuarioId: r.usuarioId,
          nivel: n,
          estado: estadoDeNivel(n),
          nota: nota.text.trim(),
          fecha: r.fecha,
        ));
      }
      Sesion.avisarCambios();
      if (mounted) snack(context, r == null ? 'Medición agregada' : 'Medición actualizada');
    }
    nota.dispose();
  }

  Future<bool> _confirmarBorrar(String que) => confirmar(context,
      titulo: 'Eliminar $que', mensaje: 'Esta acción no se puede deshacer.');

  Future<void> _borrarRegistro(RegistroEstres r) async {
    await _db.eliminarRegistro(r.id!);
    Sesion.avisarCambios();
    if (mounted) snack(context, 'Medición eliminada', icono: Icons.delete_outline_rounded);
  }

  Future<void> _borrarSesion(SesionBienestar s) async {
    await _db.eliminarSesion(s.id!);
    Sesion.avisarCambios();
    if (mounted) snack(context, 'Sesión eliminada', icono: Icons.delete_outline_rounded);
  }

  // ------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final promedio = _registros.isEmpty
        ? null
        : _registros.map((r) => r.nivel).reduce((a, b) => a + b) / _registros.length;
    final estadoProm = promedio == null ? null : estadoDeNivel(promedio.round());

    // Agrupa mediciones y sesiones por día.
    final items = <(DateTime, Object)>[
      for (final r in _registros) (r.fecha, r),
      for (final s in _sesiones) (s.fecha, s),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    final grupos = <String, List<Object>>{};
    for (final (f, o) in items) {
      grupos.putIfAbsent(fechaGrupo(f), () => []).add(o);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Historial')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: C.cian,
        foregroundColor: C.fondo,
        tooltip: 'Agregar medición',
        onPressed: () => _editar(),
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator.adaptive())
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
              children: [
                _Segmentos(
                  opciones: const ['Día', 'Semana', 'Mes'],
                  seleccionado: _periodo.index,
                  onCambio: (i) {
                    setState(() => _periodo = _Periodo.values[i]);
                    _cargar();
                  },
                ),
                const SizedBox(height: 14),
                Tarjeta(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Nivel de estrés',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 12),
                    _serie.where((v) => v != null).isEmpty
                        ? const SizedBox(
                            height: 120,
                            child: Center(child: Text('Sin mediciones', style: T.cuerpo)))
                        : GraficoLinea(
                            key: ValueKey(_periodo),
                            valores: _serie,
                            etiquetas: _etiquetas),
                  ]),
                ),
                const SizedBox(height: 12),
                if (estadoProm != null)
                  Tarjeta(
                    child: Row(children: [
                      Carita(
                          animo: animoDeEstado(estadoProm),
                          tamano: 46,
                          color: C.estado(estadoProm)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                              _periodo == _Periodo.dia
                                  ? 'Resumen del día'
                                  : 'Resumen del periodo',
                              style: T.pequeno),
                          Text(
                            switch (estadoProm) {
                              'Tranquilo' => 'Mayormente tranquila',
                              'Moderado' => 'Estrés moderado',
                              _ => 'Estrés elevado',
                            },
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          Text(
                            'Promedio ${promedio!.round()}/100 · '
                            '${_registros.length} mediciones · ${_sesiones.length} sesiones',
                            style: T.pequeno,
                          ),
                        ]),
                      ),
                    ]),
                  ),
                const SizedBox(height: 8),
                if (grupos.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(30),
                    child: Text('No hay registros en este periodo.\nToca + para agregar uno.',
                        textAlign: TextAlign.center, style: T.cuerpo),
                  ),
                for (final g in grupos.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 8),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_rounded, size: 16, color: C.cian),
                      const SizedBox(width: 8),
                      Text(g.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  for (final o in g.value)
                    o is RegistroEstres ? _itemRegistro(o) : _itemSesion(o as SesionBienestar),
                ],
              ],
            ),
    );
  }

  Widget _fondoBorrar() => Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
            color: alfa(C.rojo, .85), borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.delete_outline_rounded, color: C.blanco),
      );

  /// Detalle de la medición (READ); desde ahí se puede editar o eliminar.
  Future<void> _abrirDetalle(RegistroEstres r) async {
    final accion = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => DetalleMedicionScreen(registro: r)));
    if (accion == 'editar') {
      await _editar(r);
    } else if (accion == 'eliminar') {
      await _borrarRegistro(r);
    }
  }

  Widget _itemRegistro(RegistroEstres r) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Dismissible(
          key: ValueKey('r${r.id}'),
          direction: DismissDirection.endToStart,
          background: _fondoBorrar(),
          confirmDismiss: (_) => _confirmarBorrar('medición'),
          onDismissed: (_) => _borrarRegistro(r),
          child: Tarjeta(
            radio: 18,
            onTap: () => _abrirDetalle(r),
            padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
            child: Row(children: [
              IconoCaja(Icons.monitor_heart_outlined, color: C.estado(r.estado), tamano: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Medición · ${r.estado}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    '${hora(r.fecha)} · Nivel ${r.nivel}/100'
                    '${r.nota.isEmpty ? '' : ' · ${r.nota}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.pequeno,
                  ),
                ]),
              ),
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined, size: 20, color: C.texto2),
                onPressed: () => _editar(r),
              ),
              IconButton(
                tooltip: 'Eliminar',
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: C.rojo),
                onPressed: () async {
                  if (await _confirmarBorrar('medición')) _borrarRegistro(r);
                },
              ),
            ]),
          ),
        ),
      );

  Widget _itemSesion(SesionBienestar s) {
    final icono = switch (s.tipo) {
      'Respiración' => Icons.air_rounded,
      'Música' => Icons.music_note_rounded,
      'Vibración' => Icons.vibration_rounded,
      _ => Icons.play_circle_outline_rounded,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('s${s.id}'),
        direction: DismissDirection.endToStart,
        background: _fondoBorrar(),
        confirmDismiss: (_) => _confirmarBorrar('sesión'),
        onDismissed: (_) => _borrarSesion(s),
        child: Tarjeta(
          radio: 18,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          onTap: () => _detalleSesion(s),
          child: Row(children: [
            IconoCaja(icono, color: C.turquesa, tamano: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Sesión de ${s.tipo.toLowerCase()}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  '${s.duracionTexto} · Nivel: ${s.nivelAntes} → ${s.nivelDespues ?? '…'}',
                  style: T.pequeno,
                ),
              ]),
            ),
            const Text('›', style: TextStyle(fontSize: 24, color: C.texto3)),
          ]),
        ),
      ),
    );
  }

  void _detalleSesion(SesionBienestar s) => showModalBottomSheet(
        context: context,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Sesión de ${s.tipo.toLowerCase()}', style: T.subtitulo),
            Text('${fechaGrupo(s.fecha)} · ${hora(s.fecha)} · ${s.duracionTexto}',
                style: T.pequeno),
            const SizedBox(height: 18),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              Column(children: [
                Carita(animo: s.animoAntes, tamano: 46, color: C.texto2),
                const SizedBox(height: 6),
                Text('Antes ${s.animoAntes}/5', style: T.pequeno),
              ]),
              const Icon(Icons.arrow_forward_rounded, color: C.cian),
              Column(children: [
                Carita(animo: s.animoDespues ?? s.animoAntes, tamano: 46, color: C.cian),
                const SizedBox(height: 6),
                Text('Después ${s.animoDespues ?? '-'}/5', style: T.pequeno),
              ]),
            ]),
            if (s.comentario.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('"${s.comentario}"', textAlign: TextAlign.center, style: T.cuerpo),
            ],
            const SizedBox(height: 18),
            BotonContorno(
              texto: 'Eliminar sesión',
              icono: Icons.delete_outline_rounded,
              color: C.rojo,
              onPressed: () async {
                Navigator.pop(ctx);
                if (await _confirmarBorrar('sesión')) _borrarSesion(s);
              },
            ),
          ]),
        ),
      );
}

/// Control segmentado (Día / Semana / Mes).
class _Segmentos extends StatelessWidget {
  final List<String> opciones;
  final int seleccionado;
  final ValueChanged<int> onCambio;
  const _Segmentos(
      {required this.opciones, required this.seleccionado, required this.onCambio});

  @override
  Widget build(BuildContext context) => Segmentos(
      opciones: opciones, seleccionado: seleccionado, onCambio: onCambio);
}

class Segmentos extends StatelessWidget {
  final List<String> opciones;
  final int seleccionado;
  final ValueChanged<int> onCambio;
  const Segmentos(
      {super.key,
      required this.opciones,
      required this.seleccionado,
      required this.onCambio});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: C.tarjeta, borderRadius: BorderRadius.circular(30)),
        child: Row(children: [
          for (var i = 0; i < opciones.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onCambio(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: i == seleccionado ? C.cian : Colors.transparent,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  alignment: Alignment.center,
                  child: Text(opciones[i],
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: i == seleccionado ? C.fondo : C.texto2)),
                ),
              ),
            ),
        ]),
      );
}
