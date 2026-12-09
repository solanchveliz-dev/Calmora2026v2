import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../services/bracelet_simulation_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// Configuración de alertas de la pulsera (simulada):
/// umbral de estrés alto y vibración al alertar. UPDATE en la tabla pulsera.
class AlertasPulseraScreen extends StatefulWidget {
  const AlertasPulseraScreen({super.key});

  @override
  State<AlertasPulseraScreen> createState() => _AlertasPulseraScreenState();
}

class _AlertasPulseraScreenState extends State<AlertasPulseraScreen> {
  final _db = DatabaseHelper.instancia;
  Pulsera? _p;
  double _umbral = 65;
  bool _vibrar = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _db.obtenerPulsera(Sesion.id).then((p) {
      if (mounted) {
        setState(() {
          _p = p;
          _umbral = p.umbralAlerta.toDouble();
          _vibrar = p.alertaVibracion;
        });
      }
    });
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    await _db.actualizarPulsera(
        _p!.copyWith(umbralAlerta: _umbral.round(), alertaVibracion: _vibrar));
    Sesion.avisarCambios();
    if (!mounted) return;
    snack(context, 'Alertas actualizadas');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final estado = estadoDeNivel(_umbral.round());
    return Scaffold(
      appBar: barra(context, 'Configuración de alertas'),
      body: Fondo(
        child: _p == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                children: [
                  const Center(child: IconoHalo(Icons.notifications_active_outlined, tamano: 96)),
                  const SizedBox(height: 18),
                  const Text('¿Cuándo debemos avisarte?',
                      textAlign: TextAlign.center, style: T.subtitulo),
                  const SizedBox(height: 6),
                  const Text(
                      'Se mostrará la alerta cuando la medición simulada llegue a este nivel.',
                      textAlign: TextAlign.center,
                      style: T.cuerpo),
                  const SizedBox(height: 20),
                  Tarjeta(
                    child: Column(children: [
                      Row(children: [
                        const Expanded(
                            child: Text('Umbral de alerta',
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        Text('${_umbral.round()} / 100',
                            style: TextStyle(
                                color: C.estado(estado), fontWeight: FontWeight.w800)),
                      ]),
                      Slider.adaptive(
                        value: _umbral,
                        min: 35,
                        max: 95,
                        divisions: 12,
                        activeColor: C.estado(estado),
                        onChanged: (v) => setState(() => _umbral = v),
                      ),
                      Row(children: const [
                        Text('Más avisos', style: T.pequeno),
                        Spacer(),
                        Text('Menos avisos', style: T.pequeno),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Tarjeta(
                    child: Row(children: [
                      const IconoCaja(Icons.vibration_rounded, color: C.rosa),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Vibrar al alertar',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          Text('Se simula con la vibración del celular', style: T.pequeno),
                        ]),
                      ),
                      Switch.adaptive(
                        value: _vibrar,
                        activeTrackColor: C.cian,
                        onChanged: (v) => setState(() => _vibrar = v),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  BotonContorno(
                    texto: 'Probar alerta',
                    icono: Icons.play_arrow_rounded,
                    onPressed: () => BraceletSimulationService.instancia.vibrar(_p!),
                  ),
                  const SizedBox(height: 22),
                  BotonPildora(texto: 'Guardar', cargando: _guardando, onPressed: _guardar),
                ],
              ),
      ),
    );
  }
}
