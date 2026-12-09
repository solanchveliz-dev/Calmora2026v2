import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

/// Inicializa Supabase y ofrece el cliente al resto de servicios.
///
/// Se usa la clave PÚBLICA (anon). La seguridad real está en las políticas
/// Row Level Security de supabase/schema.sql: cada usuario solo puede leer y
/// modificar sus propias filas.
class SupabaseService {
  SupabaseService._();

  static bool _listo = false;

  /// true si hay URL y clave configuradas y la inicialización funcionó.
  static bool get disponible => _listo;

  static Future<void> iniciar() async {
    if (!Env.supabaseConfigurado || _listo) return;
    try {
      await Supabase.initialize(
        url: Env.supabaseUrl,
        anonKey: Env.supabaseAnonKey,
      );
      _listo = true;
    } catch (e) {
      debugPrint('No se pudo iniciar Supabase: $e');
    }
  }

  static SupabaseClient get cliente => Supabase.instance.client;

  /// Usuario autenticado en Supabase (la sesión se guarda en el celular).
  static User? get usuario => _listo ? cliente.auth.currentUser : null;

  /// true si el error es por falta de internet o tiempo de espera.
  static bool esErrorDeRed(Object e) =>
      e is SocketException ||
      e is TimeoutException ||
      e is http.ClientException ||
      e is AuthRetryableFetchException ||
      e.toString().contains('SocketException') ||
      e.toString().contains('Failed host lookup');

  /// Mensaje amigable en español para cualquier error de Supabase.
  static String mensaje(Object e) {
    if (esErrorDeRed(e)) {
      return 'Sin conexión a internet. Revisa tu red e inténtalo otra vez.';
    }
    if (e is AuthException) {
      final m = '${e.code ?? ''} ${e.message}'.toLowerCase();
      if (m.contains('invalid_credentials') || m.contains('invalid login')) {
        return 'Correo o contraseña incorrectos.';
      }
      if (m.contains('email_not_confirmed') || m.contains('not confirmed')) {
        return 'Primero verifica tu correo con el código que te enviamos.';
      }
      if (m.contains('user_already_exists') || m.contains('already registered')) {
        return 'Ese correo ya está registrado. Inicia sesión.';
      }
      if (m.contains('otp_expired') || m.contains('expired') || m.contains('invalid')) {
        return 'El código no es válido o ya venció. Pide uno nuevo.';
      }
      if (m.contains('weak_password') || m.contains('at least')) {
        return 'La contraseña es muy débil (mínimo 6 caracteres).';
      }
      if (m.contains('rate') || m.contains('security purposes')) {
        return 'Demasiados intentos. Espera un minuto y vuelve a intentarlo.';
      }
      if (m.contains('same_password') || m.contains('different from the old')) {
        return 'La nueva contraseña debe ser distinta de la anterior.';
      }
      return e.message;
    }
    if (e is PostgrestException) {
      if (e.code == '42501') return 'Permiso denegado por las políticas de seguridad (RLS).';
      if (e.code == '42P01') {
        return 'Falta crear las tablas en Supabase (ejecuta supabase/schema.sql).';
      }
      return 'Error de la base de datos remota: ${e.message}';
    }
    if (e is StateError) return e.message;
    return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
  }
}
