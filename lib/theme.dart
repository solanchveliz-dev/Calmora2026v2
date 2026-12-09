import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Paleta de Calmora: noche azul profunda, tarjetas índigo y acentos cian/morado.
class C {
  static const fondo = Color(0xFF0A0F2E);
  static const fondoAlto = Color(0xFF0B1F3B);
  static const tarjeta = Color(0xFF151B45);
  static const tarjetaAlta = Color(0xFF1E2560);
  static const borde = Color(0xFF2A3170);

  static const cian = Color(0xFF22E3F0);
  static const turquesa = Color(0xFF0F9F9A);
  static const azul = Color(0xFF2563EB);
  static const morado = Color(0xFF8B5CF6);
  static const lila = Color(0xFFE6D9FF);
  static const rosa = Color(0xFFEC4899);

  static const blanco = Color(0xFFFFFFFF);
  static const texto2 = Color(0xFFB4B9E0);
  static const texto3 = Color(0xFF7A80B3);

  static const verde = Color(0xFF34D399);
  static const amarillo = Color(0xFFFBBF24);
  static const rojo = Color(0xFFF87171);

  static const degradadoLogo = LinearGradient(
    colors: [cian, morado, rosa],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const degradadoTarjeta = LinearGradient(
    colors: [Color(0xFF1E2A78), Color(0xFF3B2A8F), Color(0xFF5B2B9E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const degradadoFondo = LinearGradient(
    colors: [fondoAlto, fondo],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Color según el estado de estrés.
  static Color estado(String estado) => switch (estado) {
        'Tranquilo' || 'Bajo' => verde,
        'Moderado' => amarillo,
        _ => rosa,
      };
}

/// Transparencia compatible con cualquier versión de Flutter.
Color alfa(Color c, double o) => c.withAlpha((o * 255).round());

/// Estilos de texto: Poppins para títulos, Inter para el cuerpo.
class T {
  static const titulo = TextStyle(
      fontFamily: 'Poppins', fontSize: 24, fontWeight: FontWeight.w700, color: C.blanco);
  static const subtitulo = TextStyle(
      fontFamily: 'Poppins', fontSize: 18, fontWeight: FontWeight.w600, color: C.blanco);
  static const cuerpo = TextStyle(fontSize: 14.5, color: C.texto2, height: 1.45);
  static const pequeno = TextStyle(fontSize: 12.5, color: C.texto2);
}

ThemeData construirTema() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Inter',
    // Apariencia tipo iOS (rebote, transiciones y gesto de volver).
    platform: TargetPlatform.iOS,
    colorScheme: const ColorScheme.dark(
      primary: C.cian,
      secondary: C.morado,
      surface: C.tarjeta,
      error: C.rojo,
      onPrimary: C.fondo,
    ),
  );

  return base.copyWith(
    scaffoldBackgroundColor: C.fondo,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
    }),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      foregroundColor: C.blanco,
      titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: C.blanco),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.tarjeta,
      hintStyle: const TextStyle(color: C.texto3),
      prefixIconColor: C.texto2,
      suffixIconColor: C.texto2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.borde)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.cian, width: 1.5)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.rojo)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: C.rojo, width: 1.5)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.tarjetaAlta,
      contentTextStyle: const TextStyle(color: C.blanco, fontFamily: 'Inter'),
      actionTextColor: C.cian,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.tarjeta,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.tarjeta,
      showDragHandle: true,
      dragHandleColor: C.borde,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: C.cian,
      inactiveTrackColor: C.borde,
      thumbColor: C.blanco,
      overlayColor: Color(0x3322E3F0),
      trackHeight: 5,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.cian : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(C.fondo),
      side: const BorderSide(color: C.texto3, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.cian : C.texto3),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(C.blanco),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.cian : C.borde),
    ),
    cupertinoOverrideTheme: const CupertinoThemeData(primaryColor: C.cian),
    dividerTheme: const DividerThemeData(color: C.borde, thickness: 0.6),
  );
}
