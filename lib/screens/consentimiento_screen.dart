import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'permisos_screen.dart';
import 'privacidad_datos_screen.dart';

/// Consentimiento informado. UPDATE: usuarios.consentimiento (y perfiles
/// en Supabase). [flujoInicial] = true justo después del registro.
class ConsentimientoScreen extends StatefulWidget {
  final bool flujoInicial;
  const ConsentimientoScreen({super.key, this.flujoInicial = false});

  @override
  State<ConsentimientoScreen> createState() => _ConsentimientoScreenState();
}

class _ConsentimientoScreenState extends State<ConsentimientoScreen> {
  late bool _acepto = Sesion.usuario!.consentimiento;

  Future<void> _continuar() async {
    final u = Sesion.usuario!.copyWith(consentimiento: _acepto);
    await DatabaseHelper.instancia.actualizarUsuario(u);
    Sesion.usuario = u;
    if (!mounted) return;
    snack(context, 'Consentimiento guardado');
    if (widget.flujoInicial) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const PermisosScreen()));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Consentimiento', atras: !widget.flujoInicial),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: ListView(physics: const BouncingScrollPhysics(), children: [
              const Center(child: IconoHalo(Icons.description_outlined, tamano: 100)),
              const SizedBox(height: 22),
              const Text('Consentimiento', textAlign: TextAlign.center, style: T.titulo),
              const SizedBox(height: 16),
              const Tarjeta(
                child: Text(
                  'Autorizo el uso de mis datos de bienestar (nivel de estrés simulado, '
                  'diario emocional, agenda y uso de la app) para recibir recomendaciones '
                  'personalizadas y para guardarlos en mi cuenta en la nube.\n\n'
                  'Calmora es una herramienta de apoyo al bienestar y no un dispositivo '
                  'médico. Puedo retirar este consentimiento, exportar o eliminar mis '
                  'datos cuando quiera.',
                  style: TextStyle(fontSize: 14.5, height: 1.5),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const PrivacidadDatosScreen())),
                  child: const Text('Leer la Política de Privacidad',
                      style: TextStyle(color: C.cian)),
                ),
              ),
              const SizedBox(height: 14),
              CheckboxListTile(
                value: _acepto,
                onChanged: (v) => setState(() => _acepto = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: const Text('Acepto los Términos y la Política de Privacidad'),
              ),
              const SizedBox(height: 20),
              BotonPildora(texto: 'Continuar', onPressed: _acepto ? _continuar : null),
            ]),
          ),
        ),
      ),
    );
  }
}
