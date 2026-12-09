import 'package:flutter/foundation.dart';

import '../db/database_helper.dart';
import '../models/bienestar.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../widgets/comunes.dart' show hora;

/// Centro de notificaciones dentro de la app (tabla `notificaciones`).
///
/// Genera avisos de: estrés alto, actividades de la agenda de las próximas
/// 24 horas y pausas de descanso. Respeta las preferencias del usuario.
///
/// Nota: son notificaciones dentro de la app. Para avisos del sistema con la
/// app cerrada haría falta flutter_local_notifications (no se agregó para no
/// sumar dependencias; ver README).
class NotificationService {
  NotificationService._();
  static final NotificationService instancia = NotificationService._();

  final _db = DatabaseHelper.instancia;

  /// Cantidad de no leídas (para el globito de la campana).
  final noLeidas = ValueNotifier<int>(0);

  Future<void> actualizarContador() async {
    if (!Sesion.activa) {
      noLeidas.value = 0;
      return;
    }
    noLeidas.value = await _db.contarNoLeidas(Sesion.id);
  }

  Future<void> _crear(
      {required String titulo,
      required String mensaje,
      required String tipo,
      String? referencia}) async {
    if (referencia != null && await _db.existeNotificacion(Sesion.id, referencia)) return;
    await _db.insertarNotificacion(Notificacion(
      usuarioId: Sesion.id,
      titulo: titulo,
      mensaje: mensaje,
      tipo: tipo,
      referencia: referencia,
      fecha: DateTime.now(),
    ));
  }

  /// Aviso de estrés alto (si el usuario tiene activadas las alertas).
  Future<void> alertaEstres(RegistroEstres r) async {
    if (!Sesion.activa) return;
    final p = await _db.obtenerPreferencias(Sesion.id);
    if (p['notif_general'] && p['notif_alertas']) {
      await _crear(
        titulo: 'Nivel de estrés alto (${r.nivel}/100)',
        mensaje: 'Tu pulsera (simulada) detectó un aumento. Prueba una respiración guiada.',
        tipo: 'alerta',
        referencia: 'estres:${r.id}',
      );
    }
    await actualizarContador();
  }

  /// Revisa la agenda y crea los recordatorios que correspondan.
  Future<void> revisar() async {
    if (!Sesion.activa) return;
    final p = await _db.obtenerPreferencias(Sesion.id);
    if (!p['notif_general']) {
      await actualizarContador();
      return;
    }
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final actividades = await _db.listarActividades(Sesion.id,
        desde: hoy, hasta: hoy.add(const Duration(days: 2)), completado: false);

    for (final a in actividades) {
      final momento = a.momento;
      final faltan = momento.difference(ahora);
      if (a.tipo == 'Pausa de descanso') {
        // Recordatorio de descanso: cuando llega la hora (hasta 2 h después).
        if (p['notif_recordatorios'] && faltan.inMinutes <= 0 && faltan.inHours > -2) {
          await _crear(
            titulo: 'Hora de tu pausa: ${a.titulo}',
            mensaje: 'Levántate, estírate y respira 1 minuto. Tu mente lo agradecerá.',
            tipo: 'recordatorio',
            referencia: 'pausa:${a.id}:${fechaSql(a.fechaEvento)}',
          );
        }
      } else if (faltan.inMinutes > 0 && faltan.inHours < 24) {
        await _crear(
          titulo: '${a.tipo}: ${a.titulo}',
          mensaje: a.hora.isEmpty
              ? 'Es ${_cuando(momento, hoy)}. ¡Tú puedes!'
              : 'Es ${_cuando(momento, hoy)} a las ${hora(momento)}. Organízate con calma.',
          tipo: 'agenda',
          referencia: 'agenda:${a.id}:${fechaSql(a.fechaEvento)}',
        );
      }
    }
    await actualizarContador();
  }

  String _cuando(DateTime m, DateTime hoy) =>
      DateTime(m.year, m.month, m.day) == hoy ? 'hoy' : 'mañana';
}
