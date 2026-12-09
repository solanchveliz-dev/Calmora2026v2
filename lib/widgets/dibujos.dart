import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

// ============================================================== LOGO

/// Logo oficial de Calmora: corazón con una onda suave en "S" en su interior,
/// en degradado cian → morado → rosa.
class LogoCalmora extends StatelessWidget {
  final double tamano;
  const LogoCalmora({super.key, this.tamano = 110});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(tamano), painter: _LogoPainter());
}

Path _corazon(Size s) {
  final w = s.width, h = s.height;
  return Path()
    ..moveTo(w * .5, h * .9)
    ..cubicTo(w * .14, h * .66, w * .02, h * .42, w * .12, h * .24)
    ..cubicTo(w * .24, h * .04, w * .44, h * .08, w * .5, h * .26)
    ..cubicTo(w * .56, h * .08, w * .76, h * .04, w * .88, h * .24)
    ..cubicTo(w * .98, h * .42, w * .86, h * .66, w * .5, h * .9)
    ..close();
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    final shader = C.degradadoLogo.createShader(rect);
    final grosor = s.width * .085;
    final trazo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = shader;

    // brillo
    canvas.drawPath(
        _corazon(s),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor * 1.6
          ..shader = shader
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s.width * .05));
    canvas.drawPath(_corazon(s), trazo);

    // Onda suave en forma de "S" (sin zigzag de electrocardiograma).
    final w = s.width, h = s.height;
    final pulso = Path()
      ..moveTo(w * .22, h * .52)
      ..cubicTo(w * .32, h * .34, w * .42, h * .34, w * .5, h * .5)
      ..cubicTo(w * .58, h * .66, w * .68, h * .66, w * .78, h * .48);
    canvas.drawPath(pulso, trazo..strokeWidth = grosor * .75);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ============================================================== ONDAS

/// Ondas moradas animadas para la parte inferior de Splash, Onboarding y Respiración.
class OndasMoradas extends StatefulWidget {
  final double alto;
  const OndasMoradas({super.key, this.alto = 220});

  @override
  State<OndasMoradas> createState() => _OndasMoradasState();
}

class _OndasMoradasState extends State<OndasMoradas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            size: Size(double.infinity, widget.alto),
            painter: _OndasPainter(_c.value),
          ),
        ),
      );
}

class _OndasPainter extends CustomPainter {
  final double t;
  _OndasPainter(this.t);

  @override
  void paint(Canvas canvas, Size s) {
    void onda(double base, double amp, double fase, List<Color> cols, double vel) {
      final p = Path()..moveTo(0, s.height);
      for (double x = 0; x <= s.width; x += 4) {
        final y = s.height * base +
            math.sin((x / s.width * 2 * math.pi) + fase + t * 2 * math.pi * vel) * amp;
        p.lineTo(x, y);
      }
      p
        ..lineTo(s.width, s.height)
        ..close();
      canvas.drawPath(
          p,
          Paint()
            ..shader = LinearGradient(
              colors: cols,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Offset.zero & s));
    }

    onda(.30, 18, 0, [alfa(C.azul, .35), alfa(C.morado, .25)], 1);
    onda(.48, 22, 2, [alfa(C.morado, .55), alfa(C.rosa, .25)], -1);
    onda(.68, 16, 4, [alfa(const Color(0xFF6D28D9), .85), alfa(C.azul, .5)], 1);
  }

  @override
  bool shouldRepaint(_OndasPainter old) => old.t != t;
}

// ============================================================== PULSERA

/// Ilustración de la pulsera Calmora Band (dibujada con código).
class PulseraIlustracion extends StatelessWidget {
  final double tamano;
  final bool brillo;
  const PulseraIlustracion({super.key, this.tamano = 180, this.brillo = true});

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size(tamano, tamano * 1.1), painter: _PulseraPainter(brillo));
}

class _PulseraPainter extends CustomPainter {
  final bool brillo;
  _PulseraPainter(this.brillo);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final c = Offset(w / 2, h / 2);

    if (brillo) {
      canvas.drawCircle(
          c,
          w * .5,
          Paint()
            ..shader = RadialGradient(colors: [alfa(C.cian, .25), Colors.transparent])
                .createShader(Rect.fromCircle(center: c, radius: w * .5)));
    }

    // Correa (anillo inclinado)
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-.35);
    final correa = Rect.fromCenter(center: Offset.zero, width: w * .62, height: h * .86);
    canvas.drawOval(
        correa,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .17
          ..shader = const LinearGradient(
                  colors: [Color(0xFF2B2F55), Color(0xFF14172F), Color(0xFF3A3F70)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight)
              .createShader(correa));
    canvas.drawOval(
        correa.deflate(w * .07),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = alfa(C.lila, .15));

    // Pantalla
    final pantalla = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, -h * .2), width: w * .34, height: h * .26),
        Radius.circular(w * .08));
    canvas.drawRRect(pantalla.inflate(w * .025), Paint()..color = const Color(0xFF3A3F70));
    canvas.drawRRect(pantalla, Paint()..color = const Color(0xFF070A1F));
    canvas.restore();

    // Corazón en la pantalla
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-.35);
    canvas.translate(-w * .09, -h * .2 - w * .08);
    final sz = Size.square(w * .18);
    canvas.drawPath(
        _corazon(sz),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .018
          ..shader = C.degradadoLogo.createShader(Offset.zero & sz));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ============================================================== CARITAS

/// Carita dibujada: [animo] de 1 (muy mal) a 5 (muy bien).
class Carita extends StatelessWidget {
  final int animo;
  final double tamano;
  final Color color;
  final Color? relleno;
  const Carita(
      {super.key, required this.animo, this.tamano = 40, this.color = C.cian, this.relleno});

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(tamano), painter: _CaritaPainter(animo, color, relleno));
}

int animoDeEstado(String estado) => switch (estado) {
      'Tranquilo' || 'Bajo' => 5,
      'Alto' => 2,
      _ => 3, // sin datos: carita neutral
    };

class _CaritaPainter extends CustomPainter {
  final int animo;
  final Color color;
  final Color? relleno;
  _CaritaPainter(this.animo, this.color, this.relleno);

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2;
    final c = Offset(r, r);
    if (relleno != null) canvas.drawCircle(c, r, Paint()..color = relleno!);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * .07
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, r - p.strokeWidth / 2, p);
    final ojo = Paint()..color = color;
    canvas.drawCircle(Offset(r * .68, r * .8), s.width * .06, ojo);
    canvas.drawCircle(Offset(r * 1.32, r * .8), s.width * .06, ojo);
    // boca: curva según el ánimo (-1 triste ... +1 feliz)
    final curva = (animo - 3) / 2;
    final boca = Path()
      ..moveTo(r * .62, r * 1.3)
      ..quadraticBezierTo(r, r * 1.3 + curva * r * .38, r * 1.38, r * 1.3);
    canvas.drawPath(boca, p);
  }

  @override
  bool shouldRepaint(_CaritaPainter o) =>
      o.animo != animo || o.color != color || o.relleno != relleno;
}

// ============================================================== MEDIDOR

/// Medidor semicircular con degradado (cian → morado → rosa).
class MedidorSemicircular extends StatelessWidget {
  final int nivel; // 0..100
  final double ancho;
  final Widget? centro;
  const MedidorSemicircular(
      {super.key, required this.nivel, this.ancho = 220, this.centro});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: nivel / 100),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => SizedBox(
        width: ancho,
        height: ancho * .58,
        child: CustomPaint(
          painter: _MedidorPainter(v),
          child: Align(alignment: const Alignment(0, .55), child: child),
        ),
      ),
      child: centro,
    );
  }
}

class _MedidorPainter extends CustomPainter {
  final double v;
  _MedidorPainter(this.v);

  @override
  void paint(Canvas canvas, Size s) {
    final grosor = s.width * .075;
    final rect = Rect.fromLTWH(grosor / 2, grosor / 2, s.width - grosor, s.width - grosor);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..color = alfa(C.blanco, .08);
    canvas.drawArc(rect, math.pi, math.pi, false, base);
    if (v <= 0) return;
    final shader = const SweepGradient(
      startAngle: math.pi,
      endAngle: math.pi * 2,
      colors: [C.cian, C.morado, C.rosa],
    ).createShader(rect);
    canvas.drawArc(
        rect,
        math.pi,
        math.pi * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor
          ..strokeCap = StrokeCap.round
          ..shader = shader
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawArc(
        rect,
        math.pi,
        math.pi * v,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor
          ..strokeCap = StrokeCap.round
          ..shader = shader);
    final ang = math.pi + math.pi * v;
    final r = rect.width / 2;
    final punta = rect.center + Offset(math.cos(ang) * r, math.sin(ang) * r);
    canvas.drawCircle(punta, grosor * .55, Paint()..color = C.blanco);
  }

  @override
  bool shouldRepaint(_MedidorPainter o) => o.v != v;
}

// ============================================================== ANILLO

/// Anillo de progreso (respiración y temporizador).
class AnilloProgreso extends StatelessWidget {
  final double valor;
  final double tamano;
  final double grosor;
  final Widget? child;
  const AnilloProgreso(
      {super.key, required this.valor, this.tamano = 240, this.grosor = 12, this.child});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: tamano,
        child: CustomPaint(
          painter: _AnilloPainter(valor.clamp(0, 1).toDouble(), grosor),
          child: Center(child: child),
        ),
      );
}

class _AnilloPainter extends CustomPainter {
  final double v;
  final double grosor;
  _AnilloPainter(this.v, this.grosor);

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Rect.fromLTWH(grosor / 2, grosor / 2, s.width - grosor, s.height - grosor);
    canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor
          ..color = alfa(C.cian, .12));
    if (v <= 0) return;
    final shader = const SweepGradient(
      colors: [C.turquesa, C.cian, C.azul, C.turquesa],
      transform: GradientRotation(-math.pi / 2),
    ).createShader(rect);
    for (final blur in [8.0, 0.0]) {
      canvas.drawArc(
          rect,
          -math.pi / 2,
          math.pi * 2 * v,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = grosor
            ..strokeCap = StrokeCap.round
            ..shader = shader
            ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null);
    }
  }

  @override
  bool shouldRepaint(_AnilloPainter o) => o.v != v;
}

// ============================================================== GRÁFICO

/// Gráfico de línea con relleno degradado morado y puntos cian.
class GraficoLinea extends StatelessWidget {
  final List<double?> valores; // null = sin datos
  final List<String> etiquetas;
  final double alto;
  const GraficoLinea(
      {super.key, required this.valores, required this.etiquetas, this.alto = 170});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => CustomPaint(
          size: Size(double.infinity, alto),
          painter: _LineaPainter(valores, etiquetas, t),
        ),
      );
}

class _LineaPainter extends CustomPainter {
  final List<double?> valores;
  final List<String> etiquetas;
  final double t;
  _LineaPainter(this.valores, this.etiquetas, this.t);

  @override
  void paint(Canvas canvas, Size s) {
    const izq = 28.0, abajo = 22.0, arriba = 8.0;
    final ancho = s.width - izq;
    final alto = s.height - abajo - arriba;

    final guia = Paint()
      ..color = alfa(C.blanco, .06)
      ..strokeWidth = 1;
    for (final n in [0, 50, 100]) {
      final y = arriba + alto * (1 - n / 100);
      canvas.drawLine(Offset(izq, y), Offset(s.width, y), guia);
      final tp = TextPainter(
          text: TextSpan(text: '$n', style: const TextStyle(color: C.texto3, fontSize: 10)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final n = valores.length;
    if (n == 0) return;
    Offset punto(int i, double v) => Offset(
        izq + (n == 1 ? ancho / 2 : ancho * i / (n - 1)),
        arriba + alto * (1 - (v / 100) * t));

    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      if (valores[i] != null) pts.add(punto(i, valores[i]!));
    }

    // etiquetas eje X (máximo ~7 visibles)
    final paso = (n / 7).ceil().clamp(1, n);
    for (var i = 0; i < n; i += paso) {
      final tp = TextPainter(
          text: TextSpan(
              text: etiquetas[i], style: const TextStyle(color: C.texto3, fontSize: 10.5)),
          textDirection: TextDirection.ltr)
        ..layout();
      final x = izq + (n == 1 ? ancho / 2 : ancho * i / (n - 1));
      tp.paint(canvas, Offset((x - tp.width / 2).clamp(izq - 6, s.width - tp.width),
          s.height - abajo + 6));
    }

    if (pts.isEmpty) return;
    final linea = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final cx = (a.dx + b.dx) / 2;
      linea.cubicTo(cx, a.dy, cx, b.dy, b.dx, b.dy);
    }
    final relleno = Path.from(linea)
      ..lineTo(pts.last.dx, arriba + alto)
      ..lineTo(pts.first.dx, arriba + alto)
      ..close();
    canvas.drawPath(
        relleno,
        Paint()
          ..shader = LinearGradient(
            colors: [alfa(C.morado, .55), alfa(C.morado, 0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromLTWH(0, arriba, s.width, alto)));
    canvas.drawPath(
        linea,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..shader = const LinearGradient(colors: [C.morado, C.lila, C.cian])
              .createShader(Offset.zero & s));
    for (final p in pts) {
      canvas.drawCircle(p, 4.5, Paint()..color = C.fondo);
      canvas.drawCircle(p, 3.2, Paint()..color = C.cian);
    }
  }

  @override
  bool shouldRepaint(_LineaPainter o) => o.t != t || o.valores != valores;
}
