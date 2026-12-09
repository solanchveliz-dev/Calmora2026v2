import 'package:flutter/material.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../services/notification_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'home_screen.dart' show iconoActividad, colorPrioridad;

/// Crear (CREATE) o editar (UPDATE) una actividad académica.
class AgendaFormScreen extends StatefulWidget {
  final ActividadAgenda? actividad;
  final String? tipoInicial;
  const AgendaFormScreen({super.key, this.actividad, this.tipoInicial});

  @override
  State<AgendaFormScreen> createState() => _AgendaFormScreenState();
}

class _AgendaFormScreenState extends State<AgendaFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _titulo = TextEditingController(text: widget.actividad?.titulo ?? '');
  late final _descripcion = TextEditingController(text: widget.actividad?.descripcion ?? '');
  late String _tipo = widget.actividad?.tipo ?? widget.tipoInicial ?? 'Examen';
  late String _prioridad = widget.actividad?.prioridad ?? 'Media';
  late DateTime _fecha = widget.actividad?.fechaEvento ?? DateTime.now();
  late TimeOfDay? _hora = _leerHora(widget.actividad?.hora);
  bool _guardando = false;

  bool get _editando => widget.actividad != null;

  static TimeOfDay? _leerHora(String? h) {
    if (h == null || !h.contains(':')) return null;
    final p = h.split(':');
    return TimeOfDay(hour: int.tryParse(p[0]) ?? 8, minute: int.tryParse(p[1]) ?? 0);
  }

  String get _horaTexto => _hora == null
      ? ''
      : '${_hora!.hour.toString().padLeft(2, '0')}:${_hora!.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _titulo.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    await AgendaRepository.instancia.guardar(ActividadAgenda(
      id: widget.actividad?.id,
      usuarioId: Sesion.id,
      titulo: _titulo.text.trim(),
      descripcion: _descripcion.text.trim(),
      tipo: _tipo,
      fechaEvento: DateTime(_fecha.year, _fecha.month, _fecha.day),
      hora: _horaTexto,
      prioridad: _prioridad,
      completado: widget.actividad?.completado ?? false,
    ));
    await NotificationService.instancia.revisar();
    if (!mounted) return;
    snack(context, _editando ? 'Actividad actualizada' : 'Actividad agregada a tu agenda');
    Navigator.pop(context, true);
  }

  Future<void> _eliminar() async {
    final ok = await confirmar(context,
        titulo: '¿Eliminar actividad?', mensaje: 'Se borrará de tu agenda.');
    if (!ok) return;
    await AgendaRepository.instancia.eliminar(widget.actividad!.id!);
    if (!mounted) return;
    snack(context, 'Actividad eliminada', icono: Icons.delete_outline_rounded);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, _editando ? 'Editar actividad' : 'Nueva actividad', acciones: [
        if (_editando)
          IconButton(
              tooltip: 'Eliminar',
              onPressed: _eliminar,
              icon: const Icon(Icons.delete_outline_rounded, color: C.rojo)),
      ]),
      body: Fondo(
        child: Form(
          key: _form,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            children: [
              const Text('Tipo', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in tiposActividad)
                  ChoiceChip(
                    avatar: Icon(iconoActividad(t),
                        size: 18, color: _tipo == t ? C.fondo : C.texto2),
                    label: Text(t),
                    selected: _tipo == t,
                    onSelected: (_) => setState(() => _tipo = t),
                    selectedColor: C.cian,
                    backgroundColor: C.tarjeta,
                    showCheckmark: false,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    labelStyle: TextStyle(
                        color: _tipo == t ? C.fondo : C.texto2, fontWeight: FontWeight.w600),
                  ),
              ]),
              const SizedBox(height: 18),
              TextFormField(
                controller: _titulo,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 80,
                decoration: const InputDecoration(
                    hintText: 'Título (ej. Examen de Base de Datos)',
                    prefixIcon: Icon(Icons.title_rounded)),
                validator: (v) =>
                    (v?.trim().length ?? 0) < 3 ? 'Escribe un título (mínimo 3 letras)' : null,
              ),
              TextFormField(
                controller: _descripcion,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(hintText: 'Descripción (opcional)'),
              ),
              Row(children: [
                Expanded(
                  child: Tarjeta(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _fecha,
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        lastDate: DateTime.now().add(const Duration(days: 730)),
                      );
                      if (d != null) setState(() => _fecha = d);
                    },
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_rounded, size: 18, color: C.texto2),
                      const SizedBox(width: 8),
                      Expanded(child: Text(fechaCorta(_fecha))),
                    ]),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Tarjeta(
                    onTap: () async {
                      final t = await showTimePicker(
                          context: context, initialTime: _hora ?? const TimeOfDay(hour: 8, minute: 0));
                      if (t != null) setState(() => _hora = t);
                    },
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const Icon(Icons.schedule_rounded, size: 18, color: C.texto2),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_hora == null ? 'Sin hora' : _horaTexto)),
                      if (_hora != null)
                        GestureDetector(
                          onTap: () => setState(() => _hora = null),
                          child: const Icon(Icons.close_rounded, size: 16, color: C.texto3),
                        ),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 18),
              const Text('Prioridad', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((s) =>
                      s.contains(WidgetState.selected) ? alfa(colorPrioridad(_prioridad), .25) : C.tarjeta),
                  side: const WidgetStatePropertyAll(BorderSide(color: C.borde)),
                ),
                segments: [
                  for (final p in prioridades)
                    ButtonSegment(
                        value: p,
                        label: Text(p, style: TextStyle(color: colorPrioridad(p)))),
                ],
                selected: {_prioridad},
                onSelectionChanged: (s) => setState(() => _prioridad = s.first),
              ),
              const SizedBox(height: 28),
              BotonPildora(
                  texto: _editando ? 'Guardar cambios' : 'Agregar a mi agenda',
                  cargando: _guardando,
                  onPressed: _guardar),
            ],
          ),
        ),
      ),
    );
  }
}
