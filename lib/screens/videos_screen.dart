import 'dart:async';

import 'package:flutter/material.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../services/youtube_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'herramientas.dart';
import 'video_detalle_screen.dart';

/// Biblioteca de videos reales (YouTube Data API v3): categorías,
/// buscador con debounce, paginación, miniaturas, canal y duración.
class VideosScreen extends StatefulWidget {
  final int? sesionId;
  const VideosScreen({super.key, this.sesionId});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  final _yt = YouTubeService.instancia;
  final _buscador = TextEditingController();
  final _inicio = DateTime.now();
  Timer? _debounce;

  String _categoria = YouTubeService.categorias.keys.first;
  List<VideoYouTube> _videos = [];
  String? _siguiente;
  String? _error;
  String? _aviso;
  bool _cargando = true;
  bool _cargandoMas = false;
  Set<String> _favoritos = {};

  String get _consulta => _buscador.text.trim().length >= 3
      ? '${_buscador.text.trim()} bienestar estudiantes'
      : YouTubeService.categorias[_categoria]!;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _buscador.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await _yt.buscar(_consulta);
      final favs = await FavoritosRepository.instancia.ids('video');
      if (!mounted) return;
      setState(() {
        _videos = r.videos;
        _siguiente = r.siguientePagina;
        _aviso = r.aviso;
        _favoritos = favs;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Future<void> _cargarMas() async {
    if (_siguiente == null) return;
    setState(() => _cargandoMas = true);
    try {
      final r = await _yt.buscar(_consulta, pagina: _siguiente);
      if (!mounted) return;
      setState(() {
        final ids = _videos.map((v) => v.id).toSet();
        _videos = [..._videos, ...r.videos.where((v) => !ids.contains(v.id))];
        _siguiente = r.siguientePagina;
        _cargandoMas = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargandoMas = false);
      snack(context, e.toString(), icono: Icons.error_rounded, color: C.rojo);
    }
  }

  /// Espera 700 ms después de la última tecla para no gastar cuota.
  void _alEscribir(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () {
      final t = _buscador.text.trim();
      if (t.isEmpty || t.length >= 3) _cargar();
    });
  }

  Future<void> _fav(VideoYouTube v) async {
    final es = _favoritos.contains(v.id);
    await FavoritosRepository.instancia.alternar(FavoritosRepository.deVideo(v), esFavorito: es);
    setState(() => es ? _favoritos.remove(v.id) : _favoritos.add(v.id));
  }

  void _terminar() => terminarHerramienta(
      context, widget.sesionId, DateTime.now().difference(_inicio).inSeconds);

  @override
  Widget build(BuildContext context) {
    final enSesion = widget.sesionId != null;
    return PopScope(
      canPop: !enSesion,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho) _terminar();
      },
      child: Scaffold(
        appBar: barra(context, 'Videos y consejos', acciones: [
          if (enSesion)
            TextButton(
                onPressed: _terminar,
                child: const Text('Terminar', style: TextStyle(color: C.cian))),
        ]),
        body: Fondo(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
              child: TextField(
                controller: _buscador,
                onChanged: _alEscribir,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _cargar(),
                decoration: InputDecoration(
                  hintText: 'Buscar videos (ej. ansiedad antes de un examen)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _buscador.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _buscador.clear();
                            _cargar();
                          }),
                ),
              ),
            ),
            ChipsFiltro(
              opciones: YouTubeService.categorias.keys.toList(),
              seleccion: _buscador.text.trim().length >= 3 ? '' : _categoria,
              onCambio: (c) {
                _buscador.clear();
                setState(() => _categoria = c);
                _cargar();
              },
            ),
            Expanded(child: _contenido()),
          ]),
        ),
      ),
    );
  }

  Widget _contenido() {
    if (_cargando) return const ListaSkeleton(cantidad: 3, alto: 230);
    if (_error != null) {
      return Center(
          child: SingleChildScrollView(
              child: EstadoError(mensaje: _error!, onReintentar: _cargar)));
    }
    if (_videos.isEmpty) {
      return const Center(
        child: EstadoVacio(
            icono: Icons.video_library_outlined,
            titulo: 'Sin resultados',
            mensaje: 'Prueba con otras palabras o elige una categoría.'),
      );
    }
    return RefreshIndicator.adaptive(
      onRefresh: _cargar,
      color: C.cian,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          if (_aviso != null) ...[
            Aviso(_aviso!, icono: Icons.history_rounded),
            const SizedBox(height: 10),
          ],
          for (final v in _videos) _tarjeta(v),
          if (_siguiente != null)
            BotonContorno(
              texto: _cargandoMas ? 'Cargando…' : 'Cargar más videos',
              icono: Icons.expand_more_rounded,
              onPressed: _cargandoMas ? null : _cargarMas,
            ),
          const SizedBox(height: 10),
          const Text('Contenido de YouTube. Los videos se reproducen en YouTube.',
              textAlign: TextAlign.center, style: TextStyle(color: C.texto3, fontSize: 11.5)),
        ],
      ),
    );
  }

  Widget _tarjeta(VideoYouTube v) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Tarjeta(
          padding: EdgeInsets.zero,
          onTap: () async {
            await Navigator.push(
                context, MaterialPageRoute(builder: (_) => VideoDetalleScreen(video: v)));
            final favs = await FavoritosRepository.instancia.ids('video');
            if (mounted) setState(() => _favoritos = favs);
          },
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ImagenRed(v.miniatura,
                    radio: 20, iconoError: Icons.play_circle_outline_rounded),
              ),
              Positioned.fill(
                child: Center(
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration:
                        BoxDecoration(shape: BoxShape.circle, color: alfa(Colors.black, .55)),
                    child: const Icon(Icons.play_arrow_rounded, color: C.blanco, size: 34),
                  ),
                ),
              ),
              if (v.duracion.isNotEmpty)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: alfa(Colors.black, .7), borderRadius: BorderRadius.circular(8)),
                    child: Text(v.duracion, style: const TextStyle(fontSize: 12)),
                  ),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(v.titulo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(v.canal, style: T.pequeno),
                  ]),
                ),
                IconButton(
                  tooltip: 'Favorito',
                  onPressed: () => _fav(v),
                  icon: Icon(
                      _favoritos.contains(v.id)
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _favoritos.contains(v.id) ? C.rosa : C.texto2),
                ),
              ]),
            ),
          ]),
        ),
      );
}
