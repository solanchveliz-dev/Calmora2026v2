import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import 'music_service.dart';
import 'notification_service.dart';
import 'supabase_service.dart';
import 'sync_service.dart';

/// Resultado del registro: si Supabase pide verificar el correo, la app
/// muestra la pantalla para escribir el código.
enum ResultadoRegistro { listo, verificarCorreo }

/// Autenticación con Supabase Auth.
///
/// Supabase guarda las contraseñas (cifradas con bcrypt) y entrega un token
/// de sesión que se conserva en el celular. En SQLite solo queda el perfil
/// (nombre, correo, consentimiento) enlazado por `remote_id`.
class AuthService {
  AuthService._();
  static final AuthService instancia = AuthService._();

  final _db = DatabaseHelper.instancia;

  GoTrueClient get _auth {
    if (!SupabaseService.disponible) {
      throw StateError(
          'La nube no está configurada. Ejecuta la app con --dart-define-from-file=.env');
    }
    return SupabaseService.cliente.auth;
  }

  // ------------------------------------------------------------- REGISTRO

  Future<ResultadoRegistro> registrar(
      {required String nombre, required String correo, required String password}) async {
    final r = await _auth.signUp(
      email: correo.trim().toLowerCase(),
      password: password,
      data: {'nombre': nombre.trim()},
    );
    final u = r.user;
    // Con "Confirm email" activo, Supabase devuelve un usuario sin
    // identidades cuando el correo ya estaba registrado.
    if (u != null && (u.identities?.isEmpty ?? false)) {
      throw const AuthException('User already registered', code: 'user_already_exists');
    }
    if (r.session != null && u != null) {
      await _completarIngreso(u, nombre: nombre, cuentaNueva: true);
      return ResultadoRegistro.listo;
    }
    return ResultadoRegistro.verificarCorreo;
  }

  /// Verifica el código de 6 dígitos enviado al correo.
  Future<void> verificarCorreo(String correo, String codigo) async {
    final r = await _auth.verifyOTP(
      type: OtpType.signup,
      email: correo.trim().toLowerCase(),
      token: codigo.trim(),
    );
    final u = r.user ?? _auth.currentUser;
    if (u == null) throw const AuthException('Token has expired or is invalid');
    await _completarIngreso(u, cuentaNueva: true);
  }

  Future<void> reenviarCodigo(String correo) =>
      _auth.resend(type: OtpType.signup, email: correo.trim().toLowerCase());

  // -------------------------------------------------------- INICIO SESIÓN

  Future<void> iniciarSesion(String correo, String password) async {
    final r = await _auth.signInWithPassword(
        email: correo.trim().toLowerCase(), password: password);
    if (r.user == null) throw const AuthException('Invalid login credentials');
    await _completarIngreso(r.user!);
  }

  /// Restaura la sesión guardada (también funciona sin internet).
  Future<bool> restaurarSesion() async {
    final u = SupabaseService.usuario;
    if (u == null) return false;
    // No se espera a la nube: la app abre al instante con los datos locales
    // y la sincronización sigue en segundo plano.
    await _completarIngreso(u, sincronizarAhora: false);
    unawaited(SyncService.instancia.sincronizar());
    return true;
  }

  // ------------------------------------------------- RECUPERAR CONTRASEÑA

  Future<void> enviarCodigoRecuperacion(String correo) =>
      _auth.resetPasswordForEmail(correo.trim().toLowerCase());

  Future<void> restablecerContrasena(
      {required String correo, required String codigo, required String nueva}) async {
    await _auth.verifyOTP(
      type: OtpType.recovery,
      email: correo.trim().toLowerCase(),
      token: codigo.trim(),
    );
    await _auth.updateUser(UserAttributes(password: nueva));
    final u = _auth.currentUser;
    if (u != null) await _completarIngreso(u);
  }

  // -------------------------------------------------------------- PERFIL

  /// Actualiza el nombre (SQLite + perfiles) y, si se pide, la contraseña
  /// o el correo en Supabase Auth.
  Future<String> actualizarPerfil({
    required String nombre,
    required String correo,
    String? passwordActual,
    String? passwordNueva,
  }) async {
    final u = Sesion.usuario!;
    final avisos = <String>[];

    if (!u.esInvitado) {
      // Comprobar la contraseña actual antes de cambiarla.
      if (passwordNueva != null && passwordNueva.isNotEmpty) {
        await _auth.signInWithPassword(email: u.correo, password: passwordActual ?? '');
        await _auth.updateUser(UserAttributes(password: passwordNueva));
        avisos.add('Contraseña actualizada');
      }
      final correoNuevo = correo.trim().toLowerCase();
      if (correoNuevo != u.correo) {
        await _auth.updateUser(UserAttributes(email: correoNuevo));
        avisos.add('Te enviamos un correo para confirmar el cambio de dirección');
      }
      await _auth.updateUser(UserAttributes(data: {'nombre': nombre.trim()}));
    }

    final nuevo = u.copyWith(nombre: nombre.trim());
    await _db.actualizarUsuario(nuevo);
    Sesion.usuario = nuevo;
    Sesion.avisarCambios();
    return avisos.isEmpty ? 'Perfil actualizado' : avisos.join('. ');
  }

  // ------------------------------------------------------- CERRAR SESIÓN

  Future<void> cerrarSesion() async {
    await MusicService.instancia.detener();
    if (SupabaseService.usuario != null) {
      try {
        await _auth.signOut(scope: SignOutScope.local);
      } catch (_) {
        // Sin internet también se cierra la sesión local.
      }
    }
    SyncService.instancia.reiniciarEstado();
    Sesion.cerrar();
  }

  /// Elimina la cuenta en Supabase (función eliminar_mi_cuenta, que borra
  /// en cascada todos sus datos) y luego en SQLite.
  Future<void> eliminarCuenta() async {
    final u = Sesion.usuario!;
    if (!u.esInvitado) {
      await SupabaseService.cliente.rpc('eliminar_mi_cuenta');
    }
    await _db.eliminarUsuario(u.id!);
    await cerrarSesion();
  }

  // -------------------------------------------------------------- INVITADO

  /// Modo sin cuenta: los datos se guardan solo en este celular.
  Future<void> entrarComoInvitado() async {
    const correo = 'invitado@calmora.local';
    final existente = await _db.usuarioPorCorreo(correo);
    Sesion.usuario =
        existente ?? await _db.insertarUsuario('Invitado', correo, consentimiento: false);
    SyncService.instancia.reiniciarEstado();
    unawaited(NotificationService.instancia.revisar());
  }

  // ------------------------------------------------------------- INTERNO

  /// Enlaza el usuario de Supabase con su fila local (la crea si no existe)
  /// y descarga sus datos de la nube.
  Future<Usuario> _completarIngreso(User u,
      {String? nombre, bool cuentaNueva = false, bool sincronizarAhora = true}) async {
    final correo = (u.email ?? '').toLowerCase();
    final nombreMeta = (u.userMetadata?['nombre'] as String?)?.trim();
    var local = await _db.usuarioPorRemoteId(u.id);

    if (local == null) {
      final mismoCorreo = await _db.usuarioPorCorreo(correo);
      if (mismoCorreo != null && mismoCorreo.remoteId == null) {
        // Cuenta local de la versión 1 con el mismo correo: se enlaza y sus
        // datos se suben a la nube.
        local = mismoCorreo.copyWith(remoteId: u.id);
        await _db.actualizarUsuario(local, encolar: false);
      } else {
        local = await _db.insertarUsuario(
          nombre ?? (nombreMeta?.isNotEmpty == true ? nombreMeta! : correo.split('@').first),
          correo,
          remoteId: u.id,
          filasNuevas: cuentaNueva,
        );
      }
    }
    Sesion.usuario = local;
    SyncService.instancia.reiniciarEstado();
    if (sincronizarAhora) {
      // Primero se descarga lo que haya en la nube (puede tardar un poco).
      await SyncService.instancia.sincronizar().timeout(
            const Duration(seconds: 12),
            onTimeout: () => SyncService.instancia.estado.value,
          );
      final actualizado = await _db.obtenerUsuario(local.id!);
      if (actualizado != null) Sesion.usuario = actualizado;
    }
    unawaited(NotificationService.instancia.revisar());
    return Sesion.usuario!;
  }
}
