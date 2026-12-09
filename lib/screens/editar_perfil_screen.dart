import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'registro_screen.dart' show regexCorreo;

/// UPDATE: nombre (SQLite + perfiles en Supabase), correo y contraseña
/// (Supabase Auth). La contraseña nunca se guarda en el celular.
class EditarPerfilScreen extends StatefulWidget {
  const EditarPerfilScreen({super.key});

  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: Sesion.usuario!.nombre);
  late final _correo = TextEditingController(text: Sesion.usuario!.correo);
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    for (final c in [_nombre, _correo, _actual, _nueva]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    if (_nueva.text.isNotEmpty && _actual.text.isEmpty) {
      snack(context, 'Escribe tu contraseña actual', icono: Icons.error_rounded, color: C.rojo);
      return;
    }
    setState(() => _guardando = true);
    try {
      final msg = await AuthService.instancia.actualizarPerfil(
        nombre: _nombre.text,
        correo: _correo.text,
        passwordActual: _actual.text,
        passwordNueva: _nueva.text,
      );
      if (!mounted) return;
      snack(context, msg);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Editar perfil'),
      body: Fondo(
        child: Form(
          key: _form,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 30),
            children: [
              Center(child: Avatar(Sesion.usuario!.inicial, tamano: 84)),
              const SizedBox(height: 24),
              const Text('Datos personales', style: TextStyle(color: C.cian, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    hintText: 'Nombre completo', prefixIcon: Icon(Icons.person_outline_rounded)),
                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Ingresa tu nombre' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _correo,
                enabled: !Sesion.esInvitado,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    hintText: 'Correo electrónico', prefixIcon: Icon(Icons.mail_outline_rounded)),
                validator: (v) =>
                    regexCorreo.hasMatch(v?.trim() ?? '') ? null : 'Correo no válido',
              ),
              if (!Sesion.esInvitado) ...[
              const SizedBox(height: 24),
              const Text('Cambiar contraseña (opcional)',
                  style: TextStyle(color: C.cian, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextFormField(
                controller: _actual,
                obscureText: true,
                decoration: const InputDecoration(
                    hintText: 'Contraseña actual', prefixIcon: Icon(Icons.lock_outline_rounded)),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nueva,
                obscureText: true,
                decoration: const InputDecoration(
                    hintText: 'Nueva contraseña', prefixIcon: Icon(Icons.lock_reset_rounded)),
                validator: (v) =>
                    (v != null && v.isNotEmpty && v.length < 8) ? 'Mínimo 8 caracteres' : null,
              ),
              ],
              const SizedBox(height: 28),
              BotonPildora(texto: 'Guardar cambios', cargando: _guardando, onPressed: _guardar),
            ],
          ),
        ),
      ),
    );
  }
}
