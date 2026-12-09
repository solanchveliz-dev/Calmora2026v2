import 'package:flutter/material.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'agenda_form_screen.dart';
import 'home_screen.dart' show colorPrioridad, iconoActividad;

/// Agenda académica: CRUD completo (exámenes, tareas, exposiciones,
/// entregas, horarios de estudio y pausas).
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  final _repo = AgendaRepository.instancia;
  String _vista = 'Próximas';
  List<ActividadAgenda>? _lista;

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

  DateTime get _hoy {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _cargar() async {
    List<ActividadAgenda> l;
    switch (_vista) {
      case 'Próximas':
        l = (await _repo.listar(desde: _hoy)).where((a) => !a.completado).toList();
      case 'Completadas':
        l = (await _repo.listar()).where((a) => a.completado).toList().reversed.toList();
      case 'Pasadas':
        l = (await _repo.listar(hasta: _hoy)).where((a) => !a.completado).toList().reversed.toList();
      default:
        l = await _repo.listar();
    }
    if (mounted) setState(() => _lista = l);
  }

  Future<void> _abrir([ActividadAgenda? a]) async {
    final ok = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => AgendaFormScreen(actividad: a)));
    if (ok == true) await _cargar();
  }

  Future<bool> _eliminar(ActividadAgenda a) async {
    final ok = await confirmar(context,
        titulo: '¿Eliminar actividad?', mensaje: '"${a.titulo}" se borrará de tu agenda.');
    if (!ok) return false;
    await _repo.eliminar(a.id!);
    if (mounted) snack(context, 'Actividad eliminada', icono: Icons.delete_outline_rounded);
    await _cargar();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l = _lista;
    return Scaffold(
      appBar: barra(context, 'Agenda académica'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.cian,
        foregroundColor: C.fondo,
        onPressed: () => _abrir(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Actividad', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Fondo(
        child: Column(children: [
          ChipsFiltro(
            opciones: const ['Próximas', 'Pasadas', 'Completadas', 'Todas'],
            seleccion: _vista,
            onCambio: (v) {
              setState(() => _vista = v);
              _cargar();
            },
          ),
          Expanded(
            child: l == null
                ? const ListaSkeleton()
                : l.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          child: EstadoVacio(
                            icono: Icons.event_available_rounded,
                            titulo: _vista == 'Próximas'
                                ? '¡Nada pendiente!'
                                : 'No hay actividades aquí',
                            mensaje: 'Agrega tus exámenes, tareas y exposiciones para '
                                'organizarte sin estrés.',
                            textoBoton: 'Agregar actividad',
                            onBoton: () => _abrir(),
                          ),
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final a = l[i];
                          final nuevoDia = i == 0 || l[i - 1].fechaEvento != a.fechaEvento;
                          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (nuevoDia)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
                                child: Text(fechaGrupo(a.fechaEvento),
                                    style: const TextStyle(
                                        color: C.cian, fontWeight: FontWeight.w700)),
                              ),
                            Dismissible(
                              key: ValueKey('a${a.id}'),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) => _eliminar(a),
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                    color: alfa(C.rojo, .85),
                                    borderRadius: BorderRadius.circular(18)),
                                child: const Icon(Icons.delete_outline_rounded),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _ItemActividad(
                                  a,
                                  onTap: () => _abrir(a),
                                  onCompletar: () async {
                                    await _repo.alternarCompletado(a);
                                    await _cargar();
                                  },
                                ),
                              ),
                            ),
                          ]);
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

class _ItemActividad extends StatelessWidget {
  final ActividadAgenda a;
  final VoidCallback onTap;
  final VoidCallback onCompletar;
  const _ItemActividad(this.a, {required this.onTap, required this.onCompletar});

  @override
  Widget build(BuildContext context) => Tarjeta(
        radio: 18,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
        child: Row(children: [
          Checkbox(value: a.completado, onChanged: (_) => onCompletar()),
          IconoCaja(iconoActividad(a.tipo), color: colorPrioridad(a.prioridad), tamano: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    decoration: a.completado ? TextDecoration.lineThrough : null,
                    color: a.completado ? C.texto3 : C.blanco,
                  )),
              Text('${a.tipo}${a.hora.isEmpty ? '' : ' · ${a.hora}'} · prioridad ${a.prioridad.toLowerCase()}',
                  style: T.pequeno),
            ]),
          ),
        ]),
      );
}
