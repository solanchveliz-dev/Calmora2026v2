import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import 'notification_service.dart';

/// Pulsera Calmora Band SIMULADA.
///
/// No hay un dispositivo real ni Bluetooth: la batería, la conexión y el
/// nivel de estrés se generan con Random y se guardan como cualquier dato.
/// En la interfaz se muestran siempre como "dato simulado".
class BraceletSimulationService {
  BraceletSimulationService._();
  static final BraceletSimulationService instancia = BraceletSimulationService._();

  final _rnd = Random();
  final _db = DatabaseHelper.instancia;

  /// Nivel de estrés simulado entre 15 y 94.
  int generarNivel() => 15 + _rnd.nextInt(80);

  int bateriaAlVincular() => 60 + _rnd.nextInt(41);

  int descargarBateria(int actual) => (actual - _rnd.nextInt(3)).clamp(5, 100);

  /// Mide (simulado), guarda el registro y avisa si supera el umbral.
  /// Devuelve el registro guardado y si se debe mostrar la alerta.
  Future<({RegistroEstres registro, bool alerta})> medir({String? nota}) async {
    final nivel = generarNivel();
    final nuevo = RegistroEstres.nuevo(Sesion.id, nivel,
        nota: nota ?? 'Medición simulada de la pulsera');
    final id = await _db.insertarRegistro(nuevo);
    final registro = RegistroEstres(
      id: id,
      usuarioId: nuevo.usuarioId,
      nivel: nuevo.nivel,
      estado: nuevo.estado,
      nota: nuevo.nota,
      fecha: nuevo.fecha,
    );
    final pulsera = await _db.obtenerPulsera(Sesion.id);
    final alerta = nivel >= pulsera.umbralAlerta;
    if (alerta) {
      if (pulsera.alertaVibracion) unawaited(vibrar(pulsera));
      await NotificationService.instancia.alertaEstres(registro);
    }
    return (registro: registro, alerta: alerta);
  }

  /// Simula la vibración de la pulsera con la vibración del celular.
  Future<void> vibrar(Pulsera p, {int repeticiones = 3}) async {
    final pausa = switch (p.ritmo) {
      'Fuerte' => 180,
      'Media' => 320,
      _ => 520,
    };
    for (var i = 0; i < repeticiones; i++) {
      if (p.intensidad >= 70) {
        await HapticFeedback.heavyImpact();
      } else if (p.intensidad >= 35) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
      await Future.delayed(Duration(milliseconds: pausa));
    }
  }
}
