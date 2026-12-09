import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';

/// Detalle de un video: miniatura, título, canal, duración, descripción y
/// favorito. Se reproduce en la app oficial de YouTube (o en el navegador),
/// respetando las condiciones de reproducción de YouTube.
class VideoDetalleScreen extends StatefulWidget {
  final VideoYouTube video;
  const VideoDetalleScreen({super.key, required this.video});

  @override
  State<VideoDetalleScreen> createState() => _VideoDetalleScreenState();
}

class _VideoDetalleScreenState extends State<VideoDetalleScreen> {
  bool _favorito = false;

  @override
  void initState() {
    super.initState();
    FavoritosRepository.instancia.ids('video').then((ids) {
      if (mounted) setState(() => _favorito = ids.contains(widget.video.id));
    });
  }

  Future<void> _reproducir() async {
    final ok = await launchUrl(Uri.parse(widget.video.url),
        mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      snack(context, 'No se pudo abrir YouTube', icono: Icons.error_rounded, color: C.rojo);
    }
  }

  Future<void> _fav() async {
    final r = await FavoritosRepository.instancia
        .alternar(FavoritosRepository.deVideo(widget.video), esFavorito: _favorito);
    setState(() => _favorito = r);
    if (mounted) snack(context, r ? 'Guardado en favoritos' : 'Quitado de favoritos');
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return Scaffold(
      appBar: barra(context, 'Video', acciones: [
        IconButton(
          tooltip: 'Favorito',
          onPressed: _fav,
          icon: Icon(_favorito ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _favorito ? C.rosa : C.blanco),
        ),
      ]),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
          children: [
            GestureDetector(
              onTap: _reproducir,
              child: Stack(children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ImagenRed(v.miniatura, radio: 20),
                ),
                Positioned.fill(
                  child: Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: C.cian),
                      child: const Icon(Icons.play_arrow_rounded, color: C.fondo, size: 44),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Text(v.titulo, style: T.subtitulo),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.account_circle_outlined, size: 18, color: C.texto2),
              const SizedBox(width: 6),
              Expanded(child: Text(v.canal, style: const TextStyle(color: C.cian))),
              if (v.duracion.isNotEmpty) ...[
                const Icon(Icons.schedule_rounded, size: 16, color: C.texto2),
                const SizedBox(width: 4),
                Text(v.duracion, style: T.pequeno),
              ],
            ]),
            const SizedBox(height: 18),
            BotonPildora(
                texto: 'Reproducir en YouTube',
                icono: Icons.play_circle_fill_rounded,
                onPressed: _reproducir),
            const SizedBox(height: 18),
            if (v.descripcion.isNotEmpty)
              Tarjeta(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Descripción', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(v.descripcion, style: T.cuerpo),
                ]),
              ),
            const SizedBox(height: 14),
            const Aviso(
              'Este video es de un canal externo. Calmora no realiza diagnósticos: si el '
              'malestar continúa, busca a un profesional de la salud.',
              icono: Icons.health_and_safety_outlined,
              color: C.lila,
            ),
          ],
        ),
      ),
    );
  }
}
