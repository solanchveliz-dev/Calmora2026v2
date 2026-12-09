import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import '../widgets/estados.dart';
import 'consentimiento_screen.dart';
import 'verificar_correo_screen.dart';

final regexCorreo = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

/// Registro real con Supabase Auth. La contraseña la guarda Supabase
/// (cifrada); en SQLite solo se crea el perfil enlazado por remote_id.
class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _pass = TextEditingController();
  bool _ver = false;
  bool _cargando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final r = await AuthService.instancia.registrar(
          nombre: _nombre.text, correo: _correo.text, password: _pass.text);
      if (!mounted) return;
      if (r == ResultadoRegistro.verificarCorreo) {
        setState(() => _cargando = false);
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => VerificarCorreoScreen(correo: _correo.text.trim())));
      } else {
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const ConsentimientoScreen(flujoInicial: true)),
            (_) => false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
    }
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
                  const Center(child: LogoCalmora(tamano: 64)),
                  const SizedBox(height: 14),
                  const Text('Crea tu cuenta',
                      textAlign: TextAlign.center, style: T.titulo),
                  const SizedBox(height: 22),
                  if (!SupabaseService.disponible) ...[
                    const Aviso('Para crear una cuenta en la nube configura el archivo .env.',
                        icono: Icons.cloud_off_rounded),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: _nombre,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                        hintText: 'Nombre completo',
                        prefixIcon: Icon(Icons.person_outline_rounded)),
                    validator: (v) =>
                        (v?.trim().length ?? 0) < 2 ? 'Ingresa tu nombre' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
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
                    validator: (v) {
                      final t = v ?? '';
                      if (t.length < 8) return 'Mínimo 8 caracteres';
                      if (!RegExp(r'[A-Za-z]').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) {
                        return 'Usa letras y números';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  BotonPildora(
                      texto: 'Registrarme',
                      cargando: _cargando,
                      onPressed: SupabaseService.disponible ? _registrar : null),
                  const SizedBox(height: 10),
                  const Text('Te enviaremos un código a tu correo para verificarlo.',
                      textAlign: TextAlign.center, style: T.pequeno),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('¿Ya tienes una cuenta?', style: T.pequeno),
                    TextButton(
                      onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                      child: const Text('Iniciar sesión',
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
