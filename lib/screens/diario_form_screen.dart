import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// Nuevo registro emocional (CREATE) o editar uno existente (UPDATE).
class DiarioFormScreen extends StatefulWidget {
  final EntradaDiario? entrada;
  const DiarioFormScreen({super.key, this.entrada});

  @override
  State<DiarioFormScreen> createState() => _DiarioFormScreenState();
}

class _DiarioFormScreenState extends State<DiarioFormScreen> {
  late String _emocion = widget.entrada?.emocion ?? 'Tranquilo';
  late double _intensidad = (widget.entrada?.intensidad ?? 3).toDouble();
  late String _motivo = widget.entrada?.motivo ?? '';
  late final _descripcion = TextEditingController(text: widget.entrada?.descripcion ?? '');
  late DateTime _fecha = widget.entrada?.fecha ?? DateTime.now();
  bool _guardando = false;

  bool get _editando => widget.entrada != null;

  @override
  void dispose() {
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_fecha));
    setState(() => _fecha =
        DateTime(d.year, d.month, d.day, t?.hour ?? _fecha.hour, t?.minute ?? _fecha.minute));
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    await DiarioRepository.instancia.guardar(EntradaDiario(
      id: widget.entrada?.id,
      usuarioId: Sesion.id,
      emocion: _emocion,
      intensidad: _intensidad.round(),
      motivo: _motivo,
      descripcion: _descripcion.text.trim(),
      fecha: _fecha,
    ));
    if (!mounted) return;
    snack(context, _editando ? 'Registro actualizado' : 'Registro guardado en tu diario');
    Navigator.pop(context, true);
  }

  Future<void> _eliminar() async {
    final ok = await confirmar(context,
        titulo: '¿Eliminar registro?', mensaje: 'Se borrará de tu diario.');
    if (!ok) return;
    await DiarioRepository.instancia.eliminar(widget.entrada!.id!);
    if (!mounted) return;
    snack(context, 'Registro eliminado', icono: Icons.delete_outline_rounded);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, _editando ? 'Editar registro' : 'Nuevo registro', acciones: [
        if (_editando)
          IconButton(
              tooltip: 'Eliminar',
              onPressed: _eliminar,
              icon: const Icon(Icons.delete_outline_rounded, color: C.rojo)),
      ]),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            const Text('¿Cómo te sientes?', style: T.titulo),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: .9,
              children: [
                for (final e in emociones)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _emocion = e);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: _emocion == e ? alfa(C.cian, .18) : C.tarjeta,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: _emocion == e ? C.cian : alfa(C.lila, .07), width: 1.4),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(emojisEmocion[e]!, style: const TextStyle(fontSize: 28)),
                        const SizedBox(height: 4),
                        Text(e,
                            style: TextStyle(
                                fontSize: 11.5,
                                color: _emocion == e ? C.cian : C.texto2,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Row(children: [
              const Expanded(
                  child: Text('Intensidad', style: TextStyle(fontWeight: FontWeight.w700))),
              Text('${_intensidad.round()} / 5',
                  style: const TextStyle(color: C.cian, fontWeight: FontWeight.w700)),
            ]),
            Slider.adaptive(
              value: _intensidad,
              min: 1,
              max: 5,
              divisions: 4,
              onChanged: (v) => setState(() => _intensidad = v),
            ),
            const SizedBox(height: 10),
            const Text('¿Qué lo provocó?', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in motivosDiario)
                ChoiceChip(
                  label: Text(m),
                  selected: _motivo == m,
                  onSelected: (s) => setState(() => _motivo = s ? m : ''),
                  selectedColor: C.morado,
                  backgroundColor: C.tarjeta,
                  showCheckmark: false,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                      color: _motivo == m ? C.blanco : C.texto2, fontWeight: FontWeight.w600),
                ),
            ]),
            const SizedBox(height: 20),
            TextField(
              controller: _descripcion,
              maxLines: 5,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Escribe lo que quieras recordar…'),
            ),
            Tarjeta(
              onTap: _elegirFecha,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                const Icon(Icons.calendar_today_rounded, color: C.texto2, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text('${fechaGrupo(_fecha)} · ${hora(_fecha)}')),
                const Text('Cambiar', style: TextStyle(color: C.cian)),
              ]),
            ),
            const SizedBox(height: 12),
            const Row(children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: C.texto3),
              SizedBox(width: 6),
              Expanded(
                child: Text('Tu diario es privado: solo tú puedes verlo.',
                    style: TextStyle(color: C.texto3, fontSize: 12)),
              ),
            ]),
            const SizedBox(height: 20),
            BotonPildora(
                texto: _editando ? 'Guardar cambios' : 'Guardar en mi diario',
                cargando: _guardando,
                onPressed: _guardar),
          ],
        ),
      ),
    );
  }
}
