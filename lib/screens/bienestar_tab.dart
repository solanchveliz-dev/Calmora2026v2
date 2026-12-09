import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'agenda_screen.dart';
import 'diario_screen.dart';
import 'favoritos_screen.dart';
import 'frases_screen.dart';
import 'recordatorios_screen.dart';

/// Bienestar personal: frase del día y catálogo, favoritos, diario
/// emocional, agenda académica y recordatorios de descanso.
class BienestarTab extends StatefulWidget {
  const BienestarTab({super.key});

  @override
  State<BienestarTab> createState() => _BienestarTabState();
}

class _BienestarTabState extends State<BienestarTab> {
  int _diario = 0, _pendientes = 0, _favoritos = 0;

  @override
  void initState() {
    super.initState();
    Sesion.cambios.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    Sesion.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    if (!Sesion.activa) return;
    final db = DatabaseHelper.instancia;
    final d = await db.listarDiario(Sesion.id);
    final hoy = DateTime.now();
    final p = await db.listarActividades(Sesion.id,
        desde: DateTime(hoy.year, hoy.month, hoy.day), completado: false);
    final f = await FavoritosRepository.instancia.listar();
    if (!mounted) return;
    setState(() {
      _diario = d.length;
      _pendientes = p.where((a) => a.tipo != 'Pausa de descanso').length;
      _favoritos = f.length;
    });
  }

  Future<void> _ir(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    Sesion.avisarCambios();
  }

  @override
  Widget build(BuildContext context) {
    return Fondo(
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const Text('Bienestar personal', style: T.titulo),
            const Text('Tu espacio para conocerte y organizarte.', style: T.cuerpo),
            const SizedBox(height: 18),
            FilaOpcion(
              icono: Icons.book_outlined,
              titulo: 'Diario emocional',
              subtitulo: '$_diario registros · ¿cómo te sientes hoy?',
              color: C.morado,
              onTap: () => _ir(const DiarioScreen()),
            ),
            FilaOpcion(
              icono: Icons.event_note_rounded,
              titulo: 'Agenda académica',
              subtitulo: _pendientes == 0
                  ? 'Exámenes, tareas y exposiciones'
                  : '$_pendientes pendientes próximos',
              color: C.amarillo,
              onTap: () => _ir(const AgendaScreen()),
            ),
            FilaOpcion(
              icono: Icons.self_improvement_rounded,
              titulo: 'Recordatorios de descanso',
              subtitulo: 'Programa pausas entre tus horas de estudio',
              color: C.turquesa,
              onTap: () => _ir(const RecordatoriosScreen()),
            ),
            FilaOpcion(
              icono: Icons.format_quote_rounded,
              titulo: 'Frases de bienestar',
              subtitulo: 'Frase del día y catálogo (API DummyJSON)',
              color: C.cian,
              onTap: () => _ir(const FrasesScreen()),
            ),
            FilaOpcion(
              icono: Icons.favorite_rounded,
              titulo: 'Mis favoritos',
              subtitulo: '$_favoritos guardados · frases, videos y música',
              color: C.rosa,
              onTap: () => _ir(const FavoritosScreen()),
            ),
            const SizedBox(height: 10),
            Tarjeta(
              child: Row(children: [
                const Icon(Icons.lightbulb_outline_rounded, color: C.amarillo),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Consejo: anota en tu diario cómo te sientes antes de un examen. '
                    'Con el tiempo verás qué te ayuda más. '
                    '${emojisEmocion['Tranquilo']}',
                    style: T.cuerpo,
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
