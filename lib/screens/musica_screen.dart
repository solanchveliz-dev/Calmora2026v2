import 'package:flutter/material.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../services/music_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'herramientas.dart';
import 'reproductor_screen.dart';

/// Biblioteca musical online (Jamendo) con respaldo sin conexión.
/// Si se abre desde una sesión guiada, "Terminar" lleva a la evaluación final.
class MusicaScreen extends StatefulWidget {
  final int? sesionId;
  const MusicaScreen({super.key, this.sesionId});

  @override
  State<MusicaScreen> createState() => _MusicaScreenState();
}

class _MusicaScreenState extends State<MusicaScreen> {
  final _musica = MusicService.instancia;
  final _inicio = DateTime.now();
  String _categoria = 'Relajación';
  List<PistaMusica>? _pistas;
  String? _aviso;
  bool _cargandoMas = false;
  bool _sinConexion = false;
  Set<String> _favoritos = {};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _musica.detener();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() => _pistas = null);
    final r = await _musica.buscar(_categoria);
    final favs = await FavoritosRepository.instancia.ids('musica');
    if (!mounted) return;
    setState(() {
      _pistas = r.pistas;
      _aviso = r.aviso;
      _sinConexion = r.sinConexion;
      _favoritos = favs;
    });
  }

  Future<void> _cargarMas() async {
    setState(() => _cargandoMas = true);
    final r = await _musica.buscar(_categoria, offset: _pistas!.length);
    if (!mounted) return;
    setState(() {
      final ids = _pistas!.map((p) => p.id).toSet();
      _pistas = [..._pistas!, ...r.pistas.where((p) => !ids.contains(p.id))];
      _cargandoMas = false;
    });
  }

  Future<void> _fav(PistaMusica p) async {
    final es = _favoritos.contains(p.id);
    await FavoritosRepository.instancia.alternar(FavoritosRepository.dePista(p), esFavorito: es);
    setState(() => es ? _favoritos.remove(p.id) : _favoritos.add(p.id));
  }

  void _terminar() {
    _musica.detener();
    terminarHerramienta(
        context, widget.sesionId, DateTime.now().difference(_inicio).inSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final enSesion = widget.sesionId != null;
    final l = _pistas;
    return PopScope(
      canPop: !enSesion,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho) _terminar();
      },
      child: Scaffold(
        appBar: barra(context, 'Música de calma', acciones: [
          if (enSesion)
            TextButton(
                onPressed: _terminar,
                child: const Text('Terminar', style: TextStyle(color: C.cian))),
        ]),
        body: Fondo(
          child: Column(children: [
            ChipsFiltro(
              opciones: MusicService.categorias.keys.toList(),
              seleccion: _categoria,
              onCambio: (c) {
                setState(() => _categoria = c);
                _cargar();
              },
            ),
            Expanded(
              child: l == null
                  ? const ListaSkeleton(cantidad: 6, alto: 72)
                  : RefreshIndicator.adaptive(
                      onRefresh: _cargar,
                      color: C.cian,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                        children: [
                          if (_aviso != null) ...[
                            Aviso(_aviso!, icono: Icons.cloud_off_rounded),
                            const SizedBox(height: 10),
                          ],
                          if (l.isEmpty)
                            EstadoVacio(
                              icono: Icons.music_off_outlined,
                              titulo: 'Sin pistas en esta categoría',
                              mensaje: 'Prueba otra categoría o vuelve a intentarlo.',
                              textoBoton: 'Reintentar',
                              onBoton: _cargar,
                            ),
                          for (var i = 0; i < l.length; i++) _item(l, i),
                          if (l.isNotEmpty && !_sinConexion && !l.first.local)
                            BotonContorno(
                              texto: _cargandoMas ? 'Cargando…' : 'Cargar más',
                              icono: Icons.expand_more_rounded,
                              onPressed: _cargandoMas ? null : _cargarMas,
                            ),
                          const SizedBox(height: 10),
                          const Text(
                            'Música online: Jamendo (licencias Creative Commons, uso no '
                            'comercial). Se muestra el artista de cada pista.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: C.texto3, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
            ),
            const MiniReproductor(),
          ]),
        ),
      ),
    );
  }

  Widget _item(List<PistaMusica> l, int i) {
    final p = l[i];
    return ValueListenableBuilder<PistaMusica?>(
      valueListenable: _musica.actual,
      builder: (_, actual, __) {
        final esActual = actual?.id == p.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Tarjeta(
            onTap: () => esActual ? _musica.alternar() : _musica.reproducir(l, i),
            padding: const EdgeInsets.all(10),
            borde: esActual ? alfa(C.cian, .6) : null,
            child: Row(children: [
              ImagenRed(p.portada,
                  ancho: 56,
                  alto: 56,
                  radio: 12,
                  iconoError: Icons.music_note_rounded,
                  colores: const [C.morado, C.cian]),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text('${p.artista}${p.duracion.isEmpty ? '' : ' · ${p.duracion}'}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: T.pequeno),
                ]),
              ),
              IconButton(
                tooltip: 'Favorito',
                onPressed: () => _fav(p),
                icon: Icon(
                    _favoritos.contains(p.id)
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _favoritos.contains(p.id) ? C.rosa : C.texto2),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _musica.reproduciendo,
                builder: (_, sonando, __) => Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: C.cian),
                  child: Icon(
                    esActual && sonando ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: C.fondo,
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// Barra inferior con la pista actual. Al tocarla abre el reproductor.
class MiniReproductor extends StatelessWidget {
  const MiniReproductor({super.key});

  @override
  Widget build(BuildContext context) {
    final m = MusicService.instancia;
    return ValueListenableBuilder<PistaMusica?>(
      valueListenable: m.actual,
      builder: (_, p, __) {
        if (p == null) return const SizedBox.shrink();
        return GestureDetector(
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const ReproductorScreen())),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            decoration: BoxDecoration(
              color: C.tarjetaAlta,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              boxShadow: [BoxShadow(color: alfa(Colors.black, .4), blurRadius: 20)],
            ),
            child: SafeArea(
              top: false,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  ImagenRed(p.portada, ancho: 44, alto: 44, radio: 10,
                      iconoError: Icons.graphic_eq_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(p.artista, maxLines: 1, style: T.pequeno),
                    ]),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: m.cargando,
                    builder: (_, cargando, __) => cargando
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: SizedBox.square(
                                dimension: 24,
                                child: CircularProgressIndicator.adaptive(strokeWidth: 2)))
                        : ValueListenableBuilder<bool>(
                            valueListenable: m.reproduciendo,
                            builder: (_, sonando, __) => IconButton(
                              iconSize: 40,
                              color: C.cian,
                              onPressed: m.alternar,
                              icon: Icon(sonando
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_fill_rounded),
                            ),
                          ),
                  ),
                  IconButton(
                      tooltip: 'Siguiente',
                      onPressed: m.siguiente,
                      icon: const Icon(Icons.skip_next_rounded, color: C.texto2)),
                ]),
                ValueListenableBuilder<String?>(
                  valueListenable: m.error,
                  builder: (_, e, __) => e == null
                      ? const SizedBox.shrink()
                      : Text(e, style: const TextStyle(color: C.rojo, fontSize: 12)),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
