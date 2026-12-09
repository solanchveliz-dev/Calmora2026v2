import 'dart:async';

import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 800))
    ..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), _continuar);
  }

  /// Abre (o migra) la base de datos y restaura la sesión de Supabase
  /// guardada en el celular. Funciona también sin internet.
  Future<void> _continuar() async {
    var conSesion = false;
    try {
      await DatabaseHelper.instancia.db;
      conSesion = await AuthService.instancia.restaurarSesion();
    } catch (e) {
      debugPrint('No se pudo restaurar la sesión: $e');
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, conSesion ? '/inicio' : '/onboarding');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curva = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Scaffold(
      body: Fondo(
        ondas: true,
        child: Center(
          child: FadeTransition(
            opacity: _c,
            child: ScaleTransition(
              scale: Tween(begin: .8, end: 1.0).animate(curva),
              child: const Column(mainAxisSize: MainAxisSize.min, children: [
                LogoCalmora(tamano: 110),
                SizedBox(height: 18),
                Text('Calmora',
                    style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 42,
                        fontWeight: FontWeight.w700,
                        color: C.blanco)),
                SizedBox(height: 6),
                Text('Reconoce tu estrés.\nEncuentra tu calma.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: C.texto2, fontSize: 16, height: 1.4)),
                SizedBox(height: 120),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
