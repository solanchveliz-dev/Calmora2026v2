import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import '../widgets/estados.dart';
import 'recuperar_contrasena_screen.dart';
import 'registro_screen.dart';
import 'verificar_correo_screen.dart';

/// Inicio de sesión con Supabase Auth. Al entrar se descargan los datos de
/// la nube (historial, diario, agenda, favoritos, preferencias).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _pass = TextEditingController();
  bool _ver = false;
  bool _cargando = false;

  @override
  void dispose() {
    _correo.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await AuthService.instancia.iniciarSesion(_correo.text, _pass.text);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/inicio', (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      final sinVerificar = e is AuthException &&
          ('${e.code} ${e.message}'.toLowerCase().contains('not_confirmed') ||
              e.message.toLowerCase().contains('not confirmed'));
      if (sinVerificar) {
        await AuthService.instancia.reenviarCodigo(_correo.text).catchError((_) {});
        if (!mounted) return;
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => VerificarCorreoScreen(correo: _correo.text.trim())));
        return;
      }
      snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
    }
  }

  Future<void> _invitado() async {
    await AuthService.instancia.entrarComoInvitado();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/inicio', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Fondo(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: LogoCalmora(tamano: 72)),
                  const SizedBox(height: 6),
                  const Text('Calmora',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: 'Poppins', fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 18),
                  const Text('Inicia sesión', textAlign: TextAlign.center, style: T.titulo),
                  const SizedBox(height: 6),
                  const Text('Tus datos te esperan en cualquier celular.',
                      textAlign: TextAlign.center, style: T.cuerpo),
                  const SizedBox(height: 22),
                  if (!SupabaseService.disponible) ...[
                    const Aviso(
                        'La nube no está configurada (falta el archivo .env). '
                        'Puedes usar la app sin cuenta.',
                        icono: Icons.cloud_off_rounded),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                        hintText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.mail_outline_rounded)),
                    validator: (v) =>
                        regexCorreo.hasMatch(v?.trim() ?? '') ? null : 'Correo no válido',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pass,
                    obscureText: !_ver,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      hintText: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(_ver
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(() => _ver = !_ver),
                      ),
                    ),
                    validator: (v) => (v?.isEmpty ?? true) ? 'Ingresa tu contraseña' : null,
                    onFieldSubmitted: (_) => _ingresar(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  RecuperarContrasenaScreen(correo: _correo.text.trim()))),
                      child: const Text('¿Olvidaste tu contraseña?',
                          style: TextStyle(color: C.cian, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  BotonPildora(
                      texto: 'Ingresar',
                      cargando: _cargando,
                      onPressed: SupabaseService.disponible ? _ingresar : null),
                  const SeparadorO(),
                  BotonContorno(
                    texto: 'Continuar sin cuenta',
                    icono: Icons.phone_android_rounded,
                    onPressed: _invitado,
                  ),
                  const SizedBox(height: 6),
                  const Text('Sin cuenta, los datos se guardan solo en este celular.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: C.texto3, fontSize: 12)),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('¿No tienes una cuenta?', style: T.pequeno),
                    TextButton(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const RegistroScreen())),
                      child: const Text('Regístrate',
                          style: TextStyle(color: C.cian, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
