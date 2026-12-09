import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'consentimiento_screen.dart';

/// Verificación de correo con el código que envía Supabase Auth.
class VerificarCorreoScreen extends StatefulWidget {
  final String correo;
  const VerificarCorreoScreen({super.key, required this.correo});

  @override
  State<VerificarCorreoScreen> createState() => _VerificarCorreoScreenState();
}

class _VerificarCorreoScreenState extends State<VerificarCorreoScreen> {
  final _codigo = TextEditingController();
  bool _verificando = false;
  int _espera = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _iniciarEspera();
  }

  void _iniciarEspera() {
    _timer?.cancel();
    setState(() => _espera = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_espera <= 1) t.cancel();
      if (mounted) setState(() => _espera--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _verificar() async {
    final codigo = _codigo.text.trim();
    if (!RegExp(r'^\d{6,10}$').hasMatch(codigo)) {
      snack(context, 'Escribe el código numérico del correo',
          icono: Icons.error_rounded, color: C.rojo);
      return;
    }
    setState(() => _verificando = true);
    try {
      await AuthService.instancia.verificarCorreo(widget.correo, codigo);
      if (!mounted) return;
      snack(context, '¡Correo verificado!');
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const ConsentimientoScreen(flujoInicial: true)),
          (_) => false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _verificando = false);
      snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
    }
  }

  Future<void> _reenviar() async {
    try {
      await AuthService.instancia.reenviarCodigo(widget.correo);
      _iniciarEspera();
      if (mounted) snack(context, 'Te enviamos un código nuevo');
    } catch (e) {
      if (mounted) {
        snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Verifica tu correo'),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
          children: [
            const Center(child: IconoHalo(Icons.mark_email_unread_outlined, tamano: 100)),
            const SizedBox(height: 22),
            const Text('Revisa tu bandeja', textAlign: TextAlign.center, style: T.titulo),
            const SizedBox(height: 8),
            Text('Enviamos un código a\n${widget.correo}',
                textAlign: TextAlign.center, style: T.cuerpo),
            const SizedBox(height: 4),
            const Text('Si no lo ves, revisa la carpeta de spam.',
                textAlign: TextAlign.center, style: T.pequeno),
            const SizedBox(height: 26),
            TextField(
              controller: _codigo,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                  fontFamily: 'Poppins', fontSize: 26, letterSpacing: 8, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(hintText: '······', counterText: ''),
              onSubmitted: (_) => _verificar(),
            ),
            const SizedBox(height: 20),
            BotonPildora(texto: 'Verificar', cargando: _verificando, onPressed: _verificar),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _espera > 0 ? null : _reenviar,
              child: Text(
                _espera > 0 ? 'Reenviar código en $_espera s' : 'Reenviar código',
                style: TextStyle(color: _espera > 0 ? C.texto3 : C.cian),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
