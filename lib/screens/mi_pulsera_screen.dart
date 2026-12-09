import 'dart:math';

import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import 'alertas_pulsera_screen.dart';
import 'vibracion_screen.dart';
import 'vincular_pulsera_screen.dart';

/// Estado de conexión y batería de la pulsera.
class MiPulseraScreen extends StatefulWidget {
  const MiPulseraScreen({super.key});

  @override
  State<MiPulseraScreen> createState() => _MiPulseraScreenState();
}

class _MiPulseraScreenState extends State<MiPulseraScreen> {
  final _db = DatabaseHelper.instancia;
  Pulsera? _p;
  bool _sincronizando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final p = await _db.obtenerPulsera(Sesion.id);
    if (mounted) setState(() => _p = p);
  }

  /// Sincronizar: actualiza ultima_sync y crea una medición simulada (CREATE).
  Future<void> _sincronizar() async {
    setState(() => _sincronizando = true);
    await Future.delayed(const Duration(milliseconds: 1500));
    final rnd = Random();
    final nivel = 15 + rnd.nextInt(70);
    await _db.insertarRegistro(
        RegistroEstres.nuevo(Sesion.id, nivel, nota: 'Sincronizado desde la pulsera (simulado)'));
    await _db.actualizarPulsera(_p!.copyWith(
      ultimaSync: DateTime.now(),
      bateria: (_p!.bateria - rnd.nextInt(3)).clamp(5, 100),
    ));
    await _cargar();
    if (!mounted) return;
    setState(() => _sincronizando = false);
    snack(context, 'Datos sincronizados · nueva medición: $nivel / 100',
        icono: Icons.sync_rounded);
  }

  void _estado() => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Estado del dispositivo', style: T.subtitulo),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            _dato('Modelo', _p!.nombre),
            _dato('Firmware', 'v2.4.1'),
            _dato('Batería', '${_p!.bateria} %'),
            _dato('Señal', _p!.conectada ? 'Excelente (-48 dBm)' : 'Sin señal'),
            _dato('Última sincronización', tiempoRelativo(_p!.ultimaSync)),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cerrar', style: TextStyle(color: C.cian))),
          ],
        ),
      );

  Widget _dato(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(k, style: T.pequeno)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );

  Future<void> _desvincular() async {
    final ok = await confirmar(context,
        titulo: 'Desvincular pulsera',
        mensaje: 'Dejarás de recibir mediciones y alertas hasta volver a vincularla.',
        aceptar: 'Desvincular');
    if (!ok) return;
    await _db.actualizarPulsera(_p!.copyWith(conectada: false));
    await _cargar();
    if (mounted) snack(context, 'Pulsera desvinculada', icono: Icons.link_off_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Scaffold(
      appBar: barra(context, 'Mi pulsera'),
      body: Fondo(
        child: p == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                children: [
                  Tarjeta(
                    child: Row(children: [
                      Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: C.fondo,
                          border: Border.all(color: alfa(C.cian, .4)),
                        ),
                        child: const ClipOval(
                            child: Center(child: PulseraIlustracion(tamano: 76, brillo: false))),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.nombre,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                          Text(p.conectada ? 'Conectada' : 'Desconectada',
                              style: TextStyle(color: p.conectada ? C.verde : C.texto3)),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Tarjeta(
                    child: Row(children: [
                      const Icon(Icons.battery_charging_full_rounded, color: C.verde),
                      const SizedBox(width: 10),
                      const Text('Batería'),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: p.bateria / 100,
                            minHeight: 8,
                            color: p.bateria > 20 ? C.verde : C.rojo,
                            backgroundColor: C.borde,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('${p.bateria} %',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  if (!p.conectada)
                    FilaOpcion(
                      icono: Icons.bluetooth_searching_rounded,
                      titulo: 'Vincular pulsera',
                      subtitulo: 'Tu pulsera está desconectada',
                      destacada: true,
                      onTap: () async {
                        await Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const VincularPulseraScreen()));
                        _cargar();
                      },
                    ),
                  FilaOpcion(
                    icono: Icons.sync_rounded,
                    titulo: 'Sincronizar datos',
                    subtitulo: 'Última: ${tiempoRelativo(p.ultimaSync)}',
                    onTap: _sincronizando || !p.conectada ? null : _sincronizar,
                    trailing: _sincronizando
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator.adaptive(strokeWidth: 2))
                        : null,
                  ),
                  FilaOpcion(
                      icono: Icons.info_outline_rounded,
                      titulo: 'Estado del dispositivo',
                      onTap: _estado),
                  FilaOpcion(
                    icono: Icons.vibration_rounded,
                    color: C.morado,
                    titulo: 'Vibración',
                    subtitulo: 'Intensidad ${p.intensidad} % · Ritmo ${p.ritmo}',
                    onTap: () async {
                      await Navigator.push(
                          context, MaterialPageRoute(builder: (_) => const VibracionScreen()));
                      _cargar();
                    },
                  ),
                  FilaOpcion(
                    icono: Icons.notifications_active_outlined,
                    color: C.rosa,
                    titulo: 'Configuración de alertas',
                    subtitulo: 'Avisar desde ${p.umbralAlerta}/100 · '
                        '${p.alertaVibracion ? 'con' : 'sin'} vibración',
                    onTap: () async {
                      await Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AlertasPulseraScreen()));
                      _cargar();
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                        'Calmora Band es simulada: batería, conexión y mediciones se generan '
                        'al azar y no son datos médicos.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: C.texto3, fontSize: 12)),
                  ),
                  if (p.conectada)
                    FilaOpcion(
                        icono: Icons.link_off_rounded,
                        color: C.rojo,
                        colorTitulo: C.rojo,
                        titulo: 'Desvincular',
                        onTap: _desvincular),
                ],
              ),
      ),
    );
  }
}
