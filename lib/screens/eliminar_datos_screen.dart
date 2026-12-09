import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// DELETE: elimina la cuenta en Supabase (función eliminar_mi_cuenta) y en
/// SQLite; en ambos lados ON DELETE CASCADE borra todos sus datos.
class EliminarDatosScreen extends StatefulWidget {
  const EliminarDatosScreen({super.key});

  @override
  State<EliminarDatosScreen> createState() => _EliminarDatosScreenState();
}

class _EliminarDatosScreenState extends State<EliminarDatosScreen> {
  bool _eliminando = false;

  Future<void> _eliminar(BuildContext context) async {
    final ok = await confirmar(context,
        titulo: '¿Eliminar todo?',
        mensaje: 'Se borrará tu cuenta y toda tu información de forma permanente.',
        aceptar: 'Eliminar');
    if (!ok) return;
    setState(() => _eliminando = true);
    try {
      await AuthService.instancia.eliminarCuenta();
      if (!context.mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
      snack(context, 'Tu cuenta y tus datos fueron eliminados',
          icono: Icons.delete_outline_rounded);
    } catch (e) {
      if (!context.mounted) return;
      setState(() => _eliminando = false);
      snack(context, SupabaseService.mensaje(e), icono: Icons.error_rounded, color: C.rojo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Eliminar mis datos'),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(children: [
              const IconoHalo(Icons.delete_outline_rounded, color: C.rojo, tamano: 100),
              const SizedBox(height: 22),
              const Text('Eliminar mis datos', style: T.titulo),
              const SizedBox(height: 12),
              const Text(
                'Esta acción eliminará de forma permanente tu cuenta (en el celular y '
                'en la nube), el historial de estrés, sesiones, diario emocional, agenda, '
                'favoritos, preferencias y la información de tu pulsera.',
                textAlign: TextAlign.center,
                style: T.cuerpo,
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: alfa(C.rojo, .12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: alfa(C.rojo, .4)),
                ),
                child: const Row(children: [
                  Icon(Icons.warning_amber_rounded, color: C.rojo),
                  SizedBox(width: 10),
                  Text('No se podrá deshacer.',
                      style: TextStyle(color: C.rojo, fontWeight: FontWeight.w600)),
                ]),
              ),
              const Spacer(),
              if (!Sesion.esInvitado)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Necesitas conexión a internet para eliminar tu cuenta.',
                      textAlign: TextAlign.center, style: T.pequeno),
                ),
              BotonPildora(
                texto: 'Eliminar mis datos',
                color: C.rojo,
                colorTexto: C.blanco,
                cargando: _eliminando,
                onPressed: () => _eliminar(context),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
