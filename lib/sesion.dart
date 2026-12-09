import 'package:flutter/foundation.dart';

import 'models/modelos.dart';

/// Usuario que tiene la sesión abierta mientras la app está en uso.
///
/// La autenticación la hace Supabase Auth (AuthService). Aquí se guarda el
/// usuario LOCAL de SQLite (con su id entero, que usan todas las tablas) y
/// su `remoteId`, que es el UUID de Supabase.
class Sesion {
  static Usuario? usuario;

  /// Aviso para que las pestañas recarguen cuando cambian los datos.
  static final cambios = ValueNotifier<int>(0);

  static int get id => usuario!.id!;
  static String? get remoteId => usuario?.remoteId;
  static bool get activa => usuario != null;

  /// Cuenta solo local (sin nube): no se sincroniza.
  static bool get esInvitado => usuario?.esInvitado ?? true;

  static void avisarCambios() => cambios.value++;

  static void cerrar() => usuario = null;
}
