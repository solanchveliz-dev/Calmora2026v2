import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../services/music_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';

/// Reproductor: portada, artista, barra de progreso, anterior/siguiente,
/// reproducir/pausar, favorito y licencia de la pista.
class ReproductorScreen extends StatefulWidget {
  /// true si se abrió desde Favoritos (al salir se detiene la música).
  final bool detenerAlSalir;
  const ReproductorScreen({super.key, this.detenerAlSalir = false});

  @override
  State<ReproductorScreen> createState() => _ReproductorScreenState();
}

class _ReproductorScreenState extends State<ReproductorScreen> {
  final m = MusicService.instancia;
  Set<String> _favs = {};

  @override
  void initState() {
    super.initState();
    FavoritosRepository.instancia.ids('musica').then((f) {
      if (mounted) setState(() => _favs = f);
    });
  }

  @override
  void dispose() {
    if (widget.detenerAlSalir) m.detener();
    super.dispose();
  }

  Future<void> _fav(PistaMusica p) async {
    final es = _favs.contains(p.id);
    await FavoritosRepository.instancia.alternar(FavoritosRepository.dePista(p), esFavorito: es);
    setState(() => es ? _favs.remove(p.id) : _favs.add(p.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Reproduciendo'),
      body: Fondo(
        ondas: true,
        child: ValueListenableBuilder<PistaMusica?>(
          valueListenable: m.actual,
          builder: (_, p, __) {
            if (p == null) {
              return const Center(
                child: EstadoVacio(
                    icono: Icons.music_note_rounded,
                    titulo: 'Nada en reproducción',
                    mensaje: 'Elige una pista en la biblioteca musical.'),
              );
            }
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 10, 28, 24),
                child: Column(children: [
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [BoxShadow(color: alfa(C.morado, .45), blurRadius: 40)],
                    ),
                    child: ImagenRed(p.portada,
                        ancho: 260,
                        alto: 260,
                        radio: 28,
                        iconoError: Icons.music_note_rounded,
                        colores: const [C.morado, C.cian]),
                  ),
                  const SizedBox(height: 26),
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: T.titulo.copyWith(fontSize: 21)),
                        Text(p.artista, style: const TextStyle(color: C.cian, fontSize: 15)),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'Favorito',
                      iconSize: 30,
                      onPressed: () => _fav(p),
                      icon: Icon(
                          _favs.contains(p.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _favs.contains(p.id) ? C.rosa : C.texto2),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<Duration>(
                    valueListenable: m.duracion,
                    builder: (_, total, __) => ValueListenableBuilder<Duration>(
                      valueListenable: m.posicion,
                      builder: (_, pos, __) {
                        final max =
                            total.inMilliseconds <= 0 ? 1.0 : total.inMilliseconds.toDouble();
                        return Column(children: [
                          Slider.adaptive(
                            value: pos.inMilliseconds.clamp(0, max).toDouble(),
                            max: max,
                            onChanged: (v) => m.irA(Duration(milliseconds: v.round())),
                          ),
                          Row(children: [
                            Text(mmss(pos.inSeconds), style: T.pequeno),
                            const Spacer(),
                            Text(mmss(total.inSeconds), style: T.pequeno),
                          ]),
                        ]);
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    IconButton(
                      tooltip: 'Anterior',
                      iconSize: 40,
                      onPressed: m.anterior,
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: m.cargando,
                      builder: (_, cargando, __) => ValueListenableBuilder<bool>(
                        valueListenable: m.reproduciendo,
                        builder: (_, sonando, __) => Container(
                          width: 78,
                          height: 78,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: C.cian),
                          child: cargando
                              ? const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: CircularProgressIndicator.adaptive(
                                      valueColor: AlwaysStoppedAnimation(C.fondo)))
                              : IconButton(
                                  iconSize: 44,
                                  color: C.fondo,
                                  onPressed: m.alternar,
                                  icon: Icon(
                                      sonando ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Siguiente',
                      iconSize: 40,
                      onPressed: m.haySiguiente ? m.siguiente : null,
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ]),
                  ValueListenableBuilder<String?>(
                    valueListenable: m.error,
                    builder: (_, e, __) => e == null
                        ? const SizedBox(height: 18)
                        : Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(e, style: const TextStyle(color: C.rojo)),
                          ),
                  ),
                  const Spacer(),
                  if (!p.local && p.licencia != null)
                    TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse(p.licencia!),
                          mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.copyright_rounded, size: 16, color: C.texto2),
                      label: const Text('Licencia Creative Commons · Jamendo',
                          style: TextStyle(color: C.texto2, fontSize: 12.5)),
                    )
                  else
                    const Text('Pista incluida en la app (disponible sin conexión)',
                        style: TextStyle(color: C.texto3, fontSize: 12.5)),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}
