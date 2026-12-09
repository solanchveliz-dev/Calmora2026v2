import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'registro_screen.dart' show regexCorreo;

/// Recuperación de contraseña: 1) se envía un código al correo,
/// 2) con el código se elige una contraseña nueva (Supabase Auth).
class RecuperarContrasenaScreen extends StatefulWidget {
  final String correo;
  const RecuperarContrasenaScreen({super.key, this.correo = ''});

  @override
  State<RecuperarContrasenaScreen> createState() => _RecuperarContrasenaScreenState();
}

class _RecuperarContrasenaScreenState extends State<RecuperarContrasenaScreen> {
  final _form = GlobalKey<FormState>();
  late final _correo = TextEditingController(text: widget.correo);
  final _codigo = TextEditingController();
  final _nueva = TextEditingController();
  bool _codigoEnviado = false;
  bool _cargando = false;

  @override
  void dispose() {
    for (final c in [_correo, _codigo, _nueva]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!regexCorreo.hasMatch(_correo.text.trim())) {
      snack(context, 'Escribe un correo válido', icono: Icons.error_rounded, color: C.rojo);
      return;
    }
    setState(() => _cargando = true);
    try {
      await AuthService.instancia.enviarCodigoRecuperacion(_correo.text);
      if (!mounted) return;
      setState(() {
        _codigoEnviado = true;
        _cargando = false;
      });
      snack(context, 'Si el correo está registrado, te llegará un código');
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
    }
  }

  Future<void> _cambiar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await AuthService.instancia.restablecerContrasena(
          correo: _correo.text, codigo: _codigo.text, nueva: _nueva.text);
      if (!mounted) return;
      snack(context, 'Contraseña actualizada');
      Navigator.pushNamedAndRemoveUntil(context, '/inicio', (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Recuperar contraseña'),
      body: Fondo(
        child: Form(
          key: _form,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
            children: [
              const Center(child: IconoHalo(Icons.lock_reset_rounded, tamano: 100)),
              const SizedBox(height: 22),
              Text(_codigoEnviado ? 'Crea tu nueva contraseña' : '¿Olvidaste tu contraseña?',
                  textAlign: TextAlign.center, style: T.titulo),
              const SizedBox(height: 8),
              Text(
                _codigoEnviado
                    ? 'Escribe el código que llegó a tu correo y tu nueva contraseña.'
                    : 'Te enviaremos un código para que puedas crear una nueva.',
                textAlign: TextAlign.center,
                style: T.cuerpo,
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _correo,
                enabled: !_codigoEnviado,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    hintText: 'Correo electrónico', prefixIcon: Icon(Icons.mail_outline_rounded)),
              ),
              if (_codigoEnviado) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _codigo,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                      hintText: 'Código del correo', prefixIcon: Icon(Icons.pin_outlined)),
                  validator: (v) =>
                      RegExp(r'^\d{6,10}$').hasMatch(v?.trim() ?? '') ? null : 'Código no válido',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nueva,
                  obscureText: true,
                  decoration: const InputDecoration(
                      hintText: 'Nueva contraseña', prefixIcon: Icon(Icons.lock_outline_rounded)),
                  validator: (v) => (v?.length ?? 0) < 8 ? 'Mínimo 8 caracteres' : null,
                ),
              ],
              const SizedBox(height: 24),
              BotonPildora(
                texto: _codigoEnviado ? 'Guardar contraseña' : 'Enviar código',
                cargando: _cargando,
                onPressed: !SupabaseService.disponible
                    ? null
                    : (_codigoEnviado ? _cambiar : _enviar),
              ),
              if (_codigoEnviado)
                TextButton(
                  onPressed: _cargando ? null : _enviar,
                  child: const Text('Reenviar código', style: TextStyle(color: C.cian)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
