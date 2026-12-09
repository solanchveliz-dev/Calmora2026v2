import 'package:flutter/material.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'diario_form_screen.dart';

/// Diario emocional: CRUD completo (listar, crear, editar, eliminar).
class DiarioScreen extends StatefulWidget {
  const DiarioScreen({super.key});

  @override
  State<DiarioScreen> createState() => _DiarioScreenState();
}

class _DiarioScreenState extends State<DiarioScreen> {
  final _repo = DiarioRepository.instancia;
  String _filtro = 'Todas';
  List<EntradaDiario>? _entradas;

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
    final l = await _repo.listar(emocion: _filtro == 'Todas' ? null : _filtro);
    if (mounted) setState(() => _entradas = l);
  }

  Future<void> _abrir([EntradaDiario? e]) async {
    final guardado = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => DiarioFormScreen(entrada: e)));
    if (guardado == true) await _cargar();
  }

  Future<bool> _eliminar(EntradaDiario e) async {
    final ok = await confirmar(context,
        titulo: '¿Eliminar registro?', mensaje: 'Se borrará de tu diario en todos tus dispositivos.');
    if (!ok) return false;
    await _repo.eliminar(e.id!);
    if (mounted) snack(context, 'Registro eliminado', icono: Icons.delete_outline_rounded);
    await _cargar();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l = _entradas;
    return Scaffold(
      appBar: barra(context, 'Diario emocional'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.cian,
        foregroundColor: C.fondo,
        onPressed: () => _abrir(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nuevo', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Fondo(
        child: Column(children: [
          ChipsFiltro(
            opciones: ['Todas', ...emociones],
            seleccion: _filtro,
            onCambio: (v) {
              setState(() => _filtro = v);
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
                            icono: Icons.book_outlined,
                            titulo: _filtro == 'Todas'
                                ? 'Tu diario está vacío'
                                : 'Sin registros de "$_filtro"',
                            mensaje: 'Escribir cómo te sientes ayuda a entender qué te '
                                'estresa y qué te calma.',
                            textoBoton: 'Escribir ahora',
                            onBoton: () => _abrir(),
                          ),
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 90),
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final e = l[i];
                          final nuevoDia = i == 0 ||
                              fechaGrupo(l[i - 1].fecha) != fechaGrupo(e.fecha);
                          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (nuevoDia)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
                                child: Text(fechaGrupo(e.fecha),
                                    style: const TextStyle(
                                        color: C.cian, fontWeight: FontWeight.w700)),
                              ),
                            Dismissible(
                              key: ValueKey('d${e.id}'),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) => _eliminar(e),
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
                                child: Tarjeta(
                                  radio: 18,
                                  onTap: () => _abrir(e),
                                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(e.emoji, style: const TextStyle(fontSize: 30)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(children: [
                                              Text(e.emocion,
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: 15)),
                                              const SizedBox(width: 8),
                                              _Intensidad(e.intensidad),
                                              const Spacer(),
                                              Text(hora(e.fecha), style: T.pequeno),
                                            ]),
                                            if (e.motivo.isNotEmpty)
                                              Text('Motivo: ${e.motivo}',
                                                  style: const TextStyle(
                                                      color: C.lila, fontSize: 12.5)),
                                            if (e.descripcion.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(e.descripcion,
                                                  maxLines: 3,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: T.cuerpo),
                                            ],
                                          ]),
                                    ),
                                  ]),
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

class _Intensidad extends StatelessWidget {
  final int valor;
  const _Intensidad(this.valor);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (i) => Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: i < valor ? C.cian : C.borde),
          ),
        ),
      );
}
