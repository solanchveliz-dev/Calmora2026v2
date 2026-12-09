import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pagina = PageController();
  int _i = 0;

  static const _paginas = [
    (
      null,
      'Tu bienestar,\nsiempre contigo',
      'Monitorea tu estrés, recibe alertas y accede a herramientas de calma.'
    ),
    (
      Icons.monitor_heart_outlined,
      'Detectamos tu estrés a tiempo',
      'Tu pulsera analiza tu ritmo y te avisa con una vibración discreta.'
    ),
    (
      Icons.air_rounded,
      'Recupera la calma',
      'Respiración guiada, música, videos y vibración relajante.'
    ),
  ];

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }

  void _irLogin() => Navigator.pushReplacementNamed(context, '/login');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Fondo(
        ondas: true,
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _irLogin,
                child: const Text('Omitir', style: TextStyle(color: C.texto2)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pagina,
                physics: const BouncingScrollPhysics(),
                itemCount: _paginas.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) {
                  final (icono, titulo, texto) = _paginas[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      SizedBox(
                        height: 230,
                        child: Center(
                          child: icono == null
                              ? const PulseraIlustracion(tamano: 200)
                              : IconoHalo(icono, tamano: 150),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(titulo,
                          textAlign: TextAlign.center,
                          style: T.titulo.copyWith(fontSize: 26, height: 1.2)),
                      const SizedBox(height: 12),
                      Text(texto,
                          textAlign: TextAlign.center,
                          style: T.cuerpo.copyWith(fontSize: 15.5)),
                      const SizedBox(height: 60),
                    ]),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _i ? C.cian : alfa(C.blanco, .3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
              child: BotonPildora(
                texto: 'Comenzar  ›',
                onPressed: () {
                  if (_i < 2) {
                    _pagina.nextPage(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic);
                  } else {
                    _irLogin();
                  }
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
