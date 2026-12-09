import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';

/// READ / UPDATE: intensidad y ritmo de vibración de la pulsera.
class VibracionScreen extends StatefulWidget {
  const VibracionScreen({super.key});

  @override
  State<VibracionScreen> createState() => _VibracionScreenState();
}

class _VibracionScreenState extends State<VibracionScreen> {
  final _db = DatabaseHelper.instancia;
  Pulsera? _p;
  double _intensidad = 70;
  String _ritmo = 'Suave';
  bool _probando = false;

  static const _ritmos = [
    ('Suave', 'Suave (relajante)', Icons.waves_rounded),
    ('Media', 'Intermedio', Icons.graphic_eq_rounded),
    ('Fuerte', 'Fuerte (enfoque)', Icons.bolt_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _db.obtenerPulsera(Sesion.id).then((p) {
      if (mounted) {
        setState(() {
          _p = p;
          _intensidad = p.intensidad.toDouble();
          _ritmo = p.ritmo;
        });
      }
    });
  }

  String get _nivelTexto =>
      _intensidad < 34 ? 'Baja' : (_intensidad < 67 ? 'Media' : 'Alta');

  Future<void> _probar() async {
    setState(() => _probando = true);
    final veces = switch (_ritmo) { 'Fuerte' => 6, 'Media' => 4, _ => 3 };
    final pausa = switch (_ritmo) { 'Fuerte' => 180, 'Media' => 350, _ => 600 };
    for (var i = 0; i < veces; i++) {
      if (_intensidad >= 67) {
        await HapticFeedback.heavyImpact();
      } else if (_intensidad >= 34) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
      await Future.delayed(Duration(milliseconds: pausa));
    }
    if (mounted) setState(() => _probando = false);
  }

  Future<void> _guardar() async {
    await _db.actualizarPulsera(
        _p!.copyWith(intensidad: _intensidad.round(), ritmo: _ritmo));
    if (mounted) snack(context, 'Vibración guardada · $_nivelTexto, ritmo $_ritmo');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Vibración'),
      body: Fondo(
        child: _p == null
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
                children: [
                  const Center(child: PulseraIlustracion(tamano: 150)),
                  const Text('Personaliza la vibración',
                      textAlign: TextAlign.center, style: T.subtitulo),
                  const SizedBox(height: 20),
                  Tarjeta(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Icon(Icons.vibration_rounded, color: C.cian, size: 20),
                        const SizedBox(width: 8),
                        const Text('Intensidad',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text('${_intensidad.round()} %',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                      Slider.adaptive(
                        value: _intensidad,
                        min: 0,
                        max: 100,
                        activeColor: C.cian,
                        onChanged: (v) => setState(() => _intensidad = v),
                      ),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Baja', style: T.pequeno),
                          Text('Media', style: T.pequeno),
                          Text('Alta', style: T.pequeno),
                        ],
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Tarjeta(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [
                        Icon(Icons.timeline_rounded, color: C.cian, size: 20),
                        SizedBox(width: 8),
                        Text('Ritmo de vibración',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        for (final (valor, _, icono) in _ritmos)
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _ritmo = valor),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  color: _ritmo == valor ? alfa(C.cian, .18) : C.fondo,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: _ritmo == valor ? C.cian : C.borde),
                                ),
                                child: Column(children: [
                                  Icon(icono,
                                      color: _ritmo == valor ? C.cian : C.texto2),
                                  const SizedBox(height: 6),
                                  Text(valor,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: _ritmo == valor ? C.cian : C.texto2)),
                                ]),
                              ),
                            ),
                          ),
                      ]),
                      const SizedBox(height: 8),
                      for (final (valor, texto, _) in _ritmos)
                        RadioListTile<String>.adaptive(
                          value: valor,
                          groupValue: _ritmo,
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(texto),
                          onChanged: (v) => setState(() => _ritmo = v!),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  BotonContorno(
                    texto: _probando ? 'Vibrando…' : 'Probar vibración',
                    icono: Icons.vibration_rounded,
                    onPressed: _probando ? null : _probar,
                  ),
                  const SizedBox(height: 12),
                  BotonPildora(texto: 'Guardar', onPressed: _guardar),
                ],
              ),
      ),
    );
  }
}
