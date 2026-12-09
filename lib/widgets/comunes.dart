import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../services/auth_service.dart';
import '../sesion.dart';
import '../theme.dart';
import 'dibujos.dart';

/// AppBar con la flecha "‹" estilo iOS.
PreferredSizeWidget barra(BuildContext context, String titulo,
    {List<Widget>? acciones, bool atras = true}) {
  return AppBar(
    title: Text(titulo),
    automaticallyImplyLeading: false,
    leading: atras && Navigator.canPop(context)
        ? IconButton(
            tooltip: 'Atrás',
            onPressed: () => Navigator.maybePop(context),
            icon: const Text('‹',
                style: TextStyle(fontSize: 34, height: 1, color: C.blanco)),
          )
        : null,
    actions: acciones,
  );
}

/// Botón principal tipo píldora: cian, texto oscuro y negrita.
class BotonPildora extends StatelessWidget {
  final String texto;
  final IconData? icono;
  final VoidCallback? onPressed;
  final bool cargando;
  final Color color;
  final Color colorTexto;

  const BotonPildora({
    super.key,
    required this.texto,
    this.icono,
    this.onPressed,
    this.cargando = false,
    this.color = C.cian,
    this.colorTexto = C.fondo,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: colorTexto,
          disabledBackgroundColor: alfa(color, .35),
          disabledForegroundColor: alfa(colorTexto, .6),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 16),
        ),
        onPressed: cargando
            ? null
            : onPressed == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  },
        child: cargando
            ? SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator.adaptive(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation(colorTexto)))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icono != null) ...[Icon(icono, size: 20), const SizedBox(width: 8)],
                Text(texto),
              ]),
      ),
    );
  }
}

/// Botón secundario de contorno.
class BotonContorno extends StatelessWidget {
  final String texto;
  final IconData? icono;
  final Widget? iconoWidget;
  final VoidCallback? onPressed;
  final Color color;
  const BotonContorno(
      {super.key,
      required this.texto,
      this.icono,
      this.iconoWidget,
      this.onPressed,
      this.color = C.cian});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: color == C.cian ? C.blanco : color,
            side: BorderSide(color: alfa(color, .6), width: 1.3),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          onPressed: onPressed,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (iconoWidget != null) ...[iconoWidget!, const SizedBox(width: 10)],
            if (icono != null) ...[Icon(icono, size: 20), const SizedBox(width: 8)],
            Text(texto),
          ]),
        ),
      );
}

/// Tarjeta oscura con bordes redondeados.
class Tarjeta extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Gradient? degradado;
  final Color? borde;
  final double radio;

  const Tarjeta({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.degradado,
    this.borde,
    this.radio = 20,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: degradado == null ? C.tarjeta : null,
            gradient: degradado,
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(color: borde ?? alfa(C.lila, .07)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(radio),
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
}

/// Ícono lineal dentro de un cuadro redondeado de color.
class IconoCaja extends StatelessWidget {
  final IconData icono;
  final Color color;
  final double tamano;
  const IconoCaja(this.icono, {super.key, this.color = C.cian, this.tamano = 42});

  @override
  Widget build(BuildContext context) => Container(
        width: tamano,
        height: tamano,
        decoration: BoxDecoration(
          color: alfa(color, .14),
          borderRadius: BorderRadius.circular(tamano * .3),
        ),
        child: Icon(icono, color: color, size: tamano * .52),
      );
}

/// Fila de opción: ícono, título, subtítulo y "›".
class FilaOpcion extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String? subtitulo;
  final Color color;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destacada;
  final Color? colorTitulo;

  const FilaOpcion({
    super.key,
    required this.icono,
    required this.titulo,
    this.subtitulo,
    this.color = C.cian,
    this.trailing,
    this.onTap,
    this.destacada = false,
    this.colorTitulo,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Tarjeta(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          degradado: destacada
              ? LinearGradient(colors: [alfa(C.cian, .95), alfa(C.turquesa, .9)])
              : null,
          radio: 18,
          child: Row(children: [
            IconoCaja(icono,
                color: destacada ? C.fondo : color, tamano: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titulo,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: destacada ? C.fondo : (colorTitulo ?? C.blanco))),
                if (subtitulo != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitulo!,
                      style: TextStyle(
                          fontSize: 12.5,
                          color: destacada ? alfa(C.fondo, .75) : C.texto2)),
                ],
              ]),
            ),
            trailing ??
                (onTap != null
                    ? Text('›',
                        style: TextStyle(
                            fontSize: 26,
                            height: 1,
                            color: destacada ? C.fondo : C.texto3))
                    : const SizedBox.shrink()),
          ]),
        ),
      );
}

/// Ítem de checklist con check turquesa.
class ItemCheck extends StatelessWidget {
  final String texto;
  final bool activo;
  const ItemCheck(this.texto, {super.key, this.activo = true});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: activo ? C.turquesa : Colors.transparent,
              border: Border.all(color: activo ? C.turquesa : C.borde, width: 1.5),
            ),
            child: activo
                ? const Icon(Icons.check_rounded, size: 16, color: C.blanco)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(texto,
                  style: TextStyle(
                      color: activo ? C.blanco : C.texto3, fontSize: 14.5))),
        ]),
      );
}

/// Separador "o".
class SeparadorO extends StatelessWidget {
  const SeparadorO({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Row(children: [
          Expanded(child: Divider()),
          Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('o', style: TextStyle(color: C.texto3))),
          Expanded(child: Divider()),
        ]),
      );
}

/// Ícono "G" de Google dibujado con texto (sin descargar imágenes).
class IconoG extends StatelessWidget {
  const IconoG({super.key});

  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => const SweepGradient(colors: [
          Color(0xFF4285F4), Color(0xFF34A853), Color(0xFFFBBC05),
          Color(0xFFEA4335), Color(0xFF4285F4)
        ]).createShader(r),
        child: const Text('G',
            style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: Colors.white)),
      );
}

/// Avatar circular con la inicial.
class Avatar extends StatelessWidget {
  final String inicial;
  final double tamano;
  const Avatar(this.inicial, {super.key, this.tamano = 48});

  @override
  Widget build(BuildContext context) => Container(
        width: tamano,
        height: tamano,
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: C.degradadoLogo),
        child: Container(
          alignment: Alignment.center,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: C.tarjetaAlta),
          child: Text(inicial,
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: tamano * .4,
                  color: C.blanco)),
        ),
      );
}

/// Ícono grande con halo para encabezados de pantallas informativas.
class IconoHalo extends StatelessWidget {
  final IconData icono;
  final Color color;
  final double tamano;
  const IconoHalo(this.icono, {super.key, this.color = C.cian, this.tamano = 96});

  @override
  Widget build(BuildContext context) => Container(
        width: tamano,
        height: tamano,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: alfa(color, .1),
          border: Border.all(color: alfa(color, .45), width: 1.5),
          boxShadow: [BoxShadow(color: alfa(color, .25), blurRadius: 30)],
        ),
        child: Icon(icono, color: color, size: tamano * .48),
      );
}

// ================================================================ AVISOS

void snack(BuildContext context, String texto,
    {IconData icono = Icons.check_circle_rounded, Color color = C.cian}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(icono, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(texto)),
      ]),
    ));
}

Future<bool> confirmar(BuildContext context,
    {required String titulo,
    required String mensaje,
    String aceptar = 'Eliminar',
    bool peligro = true}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo, style: T.subtitulo),
      content: Text(mensaje, style: T.cuerpo),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: C.texto2))),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: peligro ? C.rojo : C.cian, foregroundColor: C.fondo),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(aceptar),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Diálogo de cerrar sesión (tarjeta oscura). Avisa si hay cambios que
/// todavía no se subieron a la nube.
Future<void> dialogoCerrarSesion(BuildContext context) async {
  final pendientes = Sesion.activa && !Sesion.esInvitado
      ? await DatabaseHelper.instancia.contarPendientes(Sesion.id)
      : 0;
  if (!context.mounted) return;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.logout_rounded, color: C.cian, size: 44),
          const SizedBox(height: 12),
          const Text('Cerrar sesión', style: T.subtitulo),
          const SizedBox(height: 6),
          const Text('¿Deseas cerrar tu sesión?', style: T.cuerpo),
          if (pendientes > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Tienes $pendientes cambios sin subir a la nube. Se quedarán guardados en '
              'este celular y se subirán la próxima vez que inicies sesión aquí.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.amarillo, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 22),
          BotonPildora(texto: 'Sí, cerrar sesión', onPressed: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 10),
          BotonContorno(texto: 'Cancelar', onPressed: () => Navigator.pop(ctx, false)),
        ]),
      ),
    ),
  );
  if (ok == true && context.mounted) {
    await AuthService.instancia.cerrarSesion();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }
}

// ================================================================ FORMATO

const mesesCortos = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'set', 'oct', 'nov', 'dic'
];
const diasCortos = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

String dosDig(int n) => n.toString().padLeft(2, '0');
String hora(DateTime f) => '${dosDig(f.hour)}:${dosDig(f.minute)}';
String fechaCorta(DateTime f) => '${f.day} ${mesesCortos[f.month - 1]}.';

String fechaGrupo(DateTime f) {
  final hoy = DateTime.now();
  final d0 = DateTime(hoy.year, hoy.month, hoy.day);
  final d1 = DateTime(f.year, f.month, f.day);
  final dif = d0.difference(d1).inDays;
  if (dif == 0) return 'Hoy, ${fechaCorta(f)}';
  if (dif == 1) return 'Ayer, ${fechaCorta(f)}';
  return '${diasCortos[f.weekday - 1]}, ${fechaCorta(f)}';
}

String tiempoRelativo(DateTime? f) {
  if (f == null) return 'Nunca';
  final d = DateTime.now().difference(f);
  if (d.inMinutes < 1) return 'Hace un momento';
  if (d.inMinutes < 60) return 'Hace ${d.inMinutes} min';
  if (d.inHours < 24) return 'Hace ${d.inHours} h';
  return '${fechaCorta(f)} ${hora(f)}';
}

String mmss(int seg) => '${dosDig(seg ~/ 60)}:${dosDig(seg % 60)}';

/// Fondo degradado estándar de las pantallas.
class Fondo extends StatelessWidget {
  final Widget child;
  final bool ondas;
  const Fondo({super.key, required this.child, this.ondas = false});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(gradient: C.degradadoFondo),
        child: Stack(children: [
          if (ondas)
            const Positioned(
                left: 0, right: 0, bottom: 0, child: OndasMoradas(alto: 230)),
          Positioned.fill(child: child),
        ]),
      );
}
