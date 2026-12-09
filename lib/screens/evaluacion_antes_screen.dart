import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/selector_animo.dart';
import 'herramientas.dart';

/// CREATE: inicia una sesión de bienestar guardando el ánimo "antes".
class EvaluacionAntesScreen extends StatefulWidget {
  final String tipo; // Respiración, Música, Vibración, Video
  const EvaluacionAntesScreen({super.key, required this.tipo});

  @override
  State<EvaluacionAntesScreen> createState() => _EvaluacionAntesScreenState();
}

class _EvaluacionAntesScreenState extends State<EvaluacionAntesScreen> {
  int _animo = 3;
  final _comentario = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _comentario.dispose();
    super.dispose();
  }

  Future<void> _continuar() async {
    setState(() => _guardando = true);
    final db = DatabaseHelper.instancia;
    final ultimo = await db.ultimoRegistro(Sesion.id);
    final id = await db.insertarSesion(SesionBienestar(
      usuarioId: Sesion.id,
      tipo: widget.tipo,
      animoAntes: _animo,
      comentario: _comentario.text.trim(),
      nivelAntes: ultimo?.estado ?? 'Moderado',
      fecha: DateTime.now(),
    ));
    if (!mounted) return;
    abrirHerramienta(context, widget.tipo, sesionId: id, reemplazar: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Evaluación de bienestar'),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
          children: [
            const Text('¿Cómo te sientes ahora?', textAlign: TextAlign.center, style: T.titulo),
            const SizedBox(height: 4),
            const Text('Antes de la sesión', textAlign: TextAlign.center, style: T.cuerpo),
            const SizedBox(height: 34),
            SelectorAnimo(valor: _animo, onCambio: (v) => setState(() => _animo = v)),
            const SizedBox(height: 20),
            TextField(
              controller: _comentario,
              maxLines: 4,
              maxLength: 200,
              decoration: const InputDecoration(hintText: '(Opcional) Agrega un comentario...'),
            ),
            const SizedBox(height: 20),
            BotonPildora(texto: 'Continuar', cargando: _guardando, onPressed: _continuar),
          ],
        ),
      ),
    );
  }
}
