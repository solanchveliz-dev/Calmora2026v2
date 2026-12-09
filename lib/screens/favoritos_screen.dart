import 'package:flutter/material.dart';

import '../models/bienestar.dart';
import '../repositories/bienestar_repository.dart';
import '../services/music_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'reproductor_screen.dart';
import 'video_detalle_screen.dart';

/// Favoritos (frases, videos y música). Se sincronizan con la nube.
class FavoritosScreen extends StatefulWidget {
  const FavoritosScreen({super.key});

  @override
  State<FavoritosScreen> createState() => _FavoritosScreenState();
}

class _FavoritosScreenState extends State<FavoritosScreen> {
  final _repo = FavoritosRepository.instancia;
  String _filtro = 'Todos';
  List<Favorito>? _lista;

  static const _tipos = {'Todos': null, 'Frases': 'frase', 'Videos': 'video', 'Música': 'musica'};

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
    final l = await _repo.listar(tipo: _tipos[_filtro]);
    if (mounted) setState(() => _lista = l);
  }

  Future<void> _quitar(Favorito f) async {
    await _repo.eliminar(f.id!);
    if (mounted) snack(context, 'Quitado de favoritos', icono: Icons.heart_broken_outlined);
    await _cargar();
  }

  void _abrir(Favorito f) {
    switch (f.tipoRecurso) {
      case 'video':
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => VideoDetalleScreen(
                    video: VideoYouTube(
                        id: f.recursoId,
                        titulo: f.titulo,
                        canal: f.subtitulo,
                        descripcion: '',
                        miniatura: f.imagenUrl ?? ''))));
      case 'musica':
        final pista = PistaMusica(
          id: f.recursoId,
          titulo: f.titulo,
          artista: f.subtitulo,
          portada: f.imagenUrl,
          audio: f.url ?? '',
          local: f.recursoId.startsWith('local:'),
        );
        MusicService.instancia.reproducir([pista], 0);
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ReproductorScreen(detenerAlSalir: true)));
      default:
        showModalBottomSheet(
          context: context,
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.format_quote_rounded, color: C.morado, size: 36),
              Text(f.titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, height: 1.45, fontFamily: 'Poppins')),
              const SizedBox(height: 10),
              Text('— ${f.subtitulo}', style: const TextStyle(color: C.cian)),
            ]),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _lista;
    return Scaffold(
      appBar: barra(context, 'Mis favoritos'),
      body: Fondo(
        child: Column(children: [
          ChipsFiltro(
            opciones: _tipos.keys.toList(),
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
                    ? const Center(
                        child: SingleChildScrollView(
                          child: EstadoVacio(
                            icono: Icons.favorite_border_rounded,
                            titulo: 'Aún no tienes favoritos',
                            mensaje: 'Toca el corazón en frases, videos o canciones para '
                                'guardarlos aquí.',
                          ),
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                        itemCount: l.length,
                        itemBuilder: (_, i) {
                          final f = l[i];
                          final (icono, color) = switch (f.tipoRecurso) {
                            'video' => (Icons.play_circle_fill_rounded, C.azul),
                            'musica' => (Icons.music_note_rounded, C.morado),
                            _ => (Icons.format_quote_rounded, C.cian),
                          };
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Tarjeta(
                              radio: 18,
                              onTap: () => _abrir(f),
                              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                              child: Row(children: [
                                if (f.imagenUrl != null && f.imagenUrl!.isNotEmpty)
                                  ImagenRed(f.imagenUrl, ancho: 56, alto: 56, radio: 12)
                                else
                                  IconoCaja(icono, color: color, tamano: 48),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(f.titulo,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.w600)),
                                        Text(f.subtitulo,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: T.pequeno),
                                      ]),
                                ),
                                IconButton(
                                  tooltip: 'Quitar',
                                  onPressed: () => _quitar(f),
                                  icon: const Icon(Icons.favorite_rounded, color: C.rosa),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}
