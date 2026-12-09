import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/comunes.dart';

class PrivacidadDatosScreen extends StatelessWidget {
  const PrivacidadDatosScreen({super.key});

  void _politica(BuildContext context) => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Política de Privacidad', style: T.subtitulo),
          content: const SizedBox(
            height: 320,
            child: SingleChildScrollView(
              child: Text(
                '1. Datos que guardamos\n'
                'Calmora guarda tu nombre, correo, mediciones de estrés, sesiones de '
                'bienestar, diario emocional, agenda, favoritos, preferencias y la '
                'configuración de tu pulsera (simulada).\n\n'
                '2. Dónde se guardan\n'
                'Primero en tu celular (SQLite). Si tienes cuenta, se copian a tu cuenta '
                'en Supabase con conexión cifrada (HTTPS). Reglas de seguridad (RLS) '
                'impiden que otra persona vea tus datos. Las contraseñas las gestiona '
                'Supabase Auth y no se guardan en el celular.\n\n'
                '3. Para qué se usan\n'
                'Solo para mostrarte tu historial, tu progreso y recomendaciones '
                'personalizadas.\n\n'
                '4. Terceros\n'
                'No vendemos ni compartimos tus datos. Las consultas de frases (DummyJSON), '
                'videos (YouTube) y música (Jamendo) NO incluyen tu información personal '
                'ni emocional.\n\n'
                '5. Tus derechos\n'
                'Puedes exportar o eliminar todos tus datos en cualquier momento desde '
                'Privacidad y seguridad.',
                style: T.cuerpo,
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cerrar', style: TextStyle(color: C.cian))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Privacidad de datos'),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(children: [
              const IconoHalo(Icons.lock_outline_rounded, color: C.lila, tamano: 110),
              const SizedBox(height: 22),
              const Text('Privacidad de datos', style: T.titulo),
              const SizedBox(height: 20),
              const Tarjeta(
                child: Column(children: [
                  ItemCheck('Tus datos son privados y seguros.'),
                  ItemCheck('No se comparten con terceros ni con las APIs de contenido.'),
                  ItemCheck('Se usan solo para mejorar tu experiencia.'),
                  ItemCheck(
                      'Puedes gestionar, exportar o eliminar tus datos en cualquier momento.'),
                ]),
              ),
              const Spacer(),
              BotonContorno(
                  texto: 'Ver Política de Privacidad', onPressed: () => _politica(context)),
            ]),
          ),
        ),
      ),
    );
  }
}
