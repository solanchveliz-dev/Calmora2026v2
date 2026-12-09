import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/registro_screen.dart';
import 'screens/splash_screen.dart';
import 'services/supabase_service.dart';
import 'services/sync_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: C.tarjeta,
  ));
  // Supabase (si hay .env) + sincronización offline-first.
  await SupabaseService.iniciar();
  SyncService.instancia.iniciar();
  runApp(const CalmoraApp());
}

/// Flujo: Splash → Onboarding → Registro (verificar correo → consentimiento
/// → permisos → vincular pulsera) / Login → Inicio (5 pestañas).
class CalmoraApp extends StatelessWidget {
  const CalmoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calmora',
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/onboarding': (_) => const OnboardingScreen(),
        '/login': (_) => const LoginScreen(),
        '/registro': (_) => const RegistroScreen(),
        '/inicio': (_) => const HomeScreen(),
      },
    );
  }
}
