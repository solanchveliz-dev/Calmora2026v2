import 'dart:math';

final _aleatorio = Random.secure();

/// UUID versión 4 (aleatorio). Identifica cada registro de forma estable
/// entre SQLite y Supabase, así no se duplican al sincronizar.
String uuidV4() {
  final b = List<int>.generate(16, (_) => _aleatorio.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; // versión 4
  b[8] = (b[8] & 0x3f) | 0x80; // variante RFC 4122
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// Fecha y hora actual en UTC (ISO 8601). Se usa en updated_at para
/// resolver conflictos ("gana el último cambio").
String ahoraUtc() => DateTime.now().toUtc().toIso8601String();

/// Fecha "muy antigua": las filas por defecto creadas al iniciar sesión en
/// otro celular la usan para que siempre gane la copia de la nube.
const fechaAntigua = '1970-01-01T00:00:00.000Z';
