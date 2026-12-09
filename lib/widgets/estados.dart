import 'package:flutter/material.dart';

import '../services/sync_service.dart';
import '../theme.dart';
import 'comunes.dart';

/// Rectángulo "skeleton" que late mientras se carga el contenido.
class Skeleton extends StatefulWidget {
  final double alto;
  final double? ancho;
  final double radio;
  const Skeleton({super.key, this.alto = 16, this.ancho, this.radio = 12});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: .35, end: .8).animate(_c),
        child: Container(
          height: widget.alto,
          width: widget.ancho,
          decoration: BoxDecoration(
            color: C.tarjetaAlta,
            borderRadius: BorderRadius.circular(widget.radio),
          ),
        ),
      );
}

/// Lista de tarjetas skeleton (para listas que se están cargando).
class ListaSkeleton extends StatelessWidget {
  final int cantidad;
  final double alto;
  const ListaSkeleton({super.key, this.cantidad = 5, this.alto = 78});

  @override
  Widget build(BuildContext context) => ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
        itemCount: cantidad,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => Skeleton(alto: alto, radio: 18),
      );
}

/// Estado vacío personalizado.
class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String mensaje;
  final String? textoBoton;
  final VoidCallback? onBoton;
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.mensaje,
    this.textoBoton,
    this.onBoton,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 30),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconoHalo(icono, color: C.lila, tamano: 88),
          const SizedBox(height: 18),
          Text(titulo, textAlign: TextAlign.center, style: T.subtitulo),
          const SizedBox(height: 6),
          Text(mensaje, textAlign: TextAlign.center, style: T.cuerpo),
          if (textoBoton != null && onBoton != null) ...[
            const SizedBox(height: 18),
            SizedBox(width: 220, child: BotonPildora(texto: textoBoton!, onPressed: onBoton)),
          ],
        ]),
      );
}

/// Mensaje de error amigable con botón para reintentar.
class EstadoError extends StatelessWidget {
  final String mensaje;
  final VoidCallback? onReintentar;
  final IconData icono;
  const EstadoError(
      {super.key, required this.mensaje, this.onReintentar, this.icono = Icons.cloud_off_rounded});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(30),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icono, color: C.texto2, size: 52),
          const SizedBox(height: 12),
          const Text('Algo no salió como esperábamos', style: T.subtitulo,
              textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(mensaje, textAlign: TextAlign.center, style: T.cuerpo),
          if (onReintentar != null) ...[
            const SizedBox(height: 18),
            SizedBox(width: 180, child: BotonPildora(texto: 'Reintentar', onPressed: onReintentar)),
          ],
        ]),
      );
}

/// Aviso pequeño (sin conexión, datos guardados, etc.).
class Aviso extends StatelessWidget {
  final String texto;
  final IconData icono;
  final Color color;
  const Aviso(this.texto,
      {super.key, this.icono = Icons.info_outline_rounded, this.color = C.amarillo});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: alfa(color, .12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: alfa(color, .35)),
        ),
        child: Row(children: [
          Icon(icono, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(texto, style: TextStyle(color: color, fontSize: 12.5))),
        ]),
      );
}

/// Chips de filtro horizontales (categorías).
class ChipsFiltro extends StatelessWidget {
  final List<String> opciones;
  final String seleccion;
  final ValueChanged<String> onCambio;
  const ChipsFiltro(
      {super.key, required this.opciones, required this.seleccion, required this.onCambio});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          children: [
            for (final c in opciones)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(c),
                  selected: seleccion == c,
                  onSelected: (_) => onCambio(c),
                  selectedColor: C.cian,
                  backgroundColor: C.tarjeta,
                  showCheckmark: false,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                      color: seleccion == c ? C.fondo : C.texto2, fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      );
}

/// Imagen de internet con placeholder y error personalizados.
class ImagenRed extends StatelessWidget {
  final String? url;
  final double? ancho;
  final double? alto;
  final double radio;
  final IconData iconoError;
  final List<Color> colores;
  const ImagenRed(this.url,
      {super.key,
      this.ancho,
      this.alto,
      this.radio = 14,
      this.iconoError = Icons.image_outlined,
      this.colores = const [C.morado, C.azul]});

  @override
  Widget build(BuildContext context) {
    final respaldo = Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(gradient: LinearGradient(colors: colores)),
      child: Icon(iconoError, color: alfa(C.blanco, .8)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: url == null || url!.isEmpty
          ? respaldo
          : Image.network(
              url!,
              width: ancho,
              height: alto,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progreso) => progreso == null
                  ? child
                  : SizedBox(
                      width: ancho, height: alto, child: Skeleton(alto: alto ?? 60, radio: 0)),
              errorBuilder: (_, __, ___) => respaldo,
            ),
    );
  }
}

/// Indicador del estado de sincronización con la nube.
class IndicadorSync extends StatelessWidget {
  final bool compacto;
  final VoidCallback? onTap;
  const IndicadorSync({super.key, this.compacto = false, this.onTap});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<EstadoSync>(
        valueListenable: SyncService.instancia.estado,
        builder: (_, e, __) {
          final (icono, color) = switch (e.fase) {
            FaseSync.desactivada => (Icons.phone_android_rounded, C.texto3),
            FaseSync.sincronizando => (Icons.sync_rounded, C.cian),
            FaseSync.ok => e.pendientes > 0
                ? (Icons.cloud_upload_outlined, C.amarillo)
                : (Icons.cloud_done_rounded, C.verde),
            FaseSync.sinConexion => (Icons.cloud_off_rounded, C.amarillo),
            FaseSync.error => (Icons.error_outline_rounded, C.rojo),
            FaseSync.inactiva => (Icons.cloud_queue_rounded, C.texto2),
          };
          final contenido = Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icono, size: 16, color: color),
            if (!compacto) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(e.texto,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontSize: 12.5)),
              ),
            ],
          ]);
          return GestureDetector(onTap: onTap, child: contenido);
        },
      );
}
