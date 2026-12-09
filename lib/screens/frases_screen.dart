import 'package:flutter/material.dart';

import '../models/modelos.dart';
import '../repositories/bienestar_repository.dart';
import '../services/quotes_service.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';

/// Frase del día (GET /quotes/random) y catálogo (GET /quotes) de
/// DummyJSON, filtrados para el bienestar, con favoritos y caché local.
class FrasesScreen extends StatefulWidget {
  const FrasesScreen({super.key});

  @override
  State<FrasesScreen> createState() => _FrasesScreenState();
}

class _FrasesScreenState extends State<FrasesScreen> {
  final _servicio = QuotesService.instancia;
  final _favs = FavoritosRepository.instancia;

  ({Frase frase, bool sinConexion})? _delDia;
  List<Frase> _catalogo = [];
  bool _sinConexion = false;
  bool _cargando = true;
  bool _cargandoMas = false;
  int _pagina = 0;
  Set<String> _favoritos = {};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    final dia = await _servicio.fraseDelDia();
    final cat = await _servicio.catalogo(pagina: 0);
    final favs = await _favs.ids('frase');
    if (!mounted) return;
    setState(() {
      _delDia = dia;
      _catalogo = cat.frases;
      _sinConexion = cat.sinConexion;
      _pagina = 0;
      _favoritos = favs;
      _cargando = false;
    });
  }

  Future<void> _nuevaDelDia() async {
    final dia = await _servicio.fraseDelDia(nueva: true);
    if (mounted) setState(() => _delDia = dia);
  }

  Future<void> _cargarMas() async {
    setState(() => _cargandoMas = true);
    final cat = await _servicio.catalogo(pagina: _pagina + 1);
    if (!mounted) return;
    setState(() {
      _pagina++;
      final ids = _catalogo.map((f) => f.id).toSet();
      _catalogo = [..._catalogo, ...cat.frases.where((f) => !ids.contains(f.id))];
      _sinConexion = cat.sinConexion;
      _cargandoMas = false;
    });
    if (cat.frases.isEmpty && mounted) {
      snack(context, 'No hay más frases disponibles', icono: Icons.info_outline_rounded);
    }
  }

  Future<void> _alternarFav(Frase f) async {
    final es = _favoritos.contains('${f.id}');
    await _favs.alternar(FavoritosRepository.deFrase(f), esFavorito: es);
    setState(() => es ? _favoritos.remove('${f.id}') : _favoritos.add('${f.id}'));
    if (mounted) snack(context, es ? 'Quitada de favoritos' : 'Guardada en favoritos');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Frases de bienestar'),
      body: Fondo(
        child: _cargando
            ? const ListaSkeleton(cantidad: 5, alto: 96)
            : RefreshIndicator.adaptive(
                onRefresh: _cargar,
                color: C.cian,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                  children: [
                    if (_delDia != null) _fraseDelDia(_delDia!.frase),
                    const SizedBox(height: 16),
                    if (_sinConexion)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Aviso('Sin conexión: mostrando frases guardadas en el celular.',
                            icono: Icons.cloud_off_rounded),
                      ),
                    const Text('Catálogo', style: T.subtitulo),
                    const Text('Fuente: dummyjson.com · seleccionadas para el bienestar',
                        style: T.pequeno),
                    const SizedBox(height: 10),
                    if (_catalogo.isEmpty)
                      EstadoVacio(
                        icono: Icons.format_quote_rounded,
                        titulo: 'Sin frases por ahora',
                        mensaje: 'Desliza hacia abajo para intentarlo de nuevo.',
                        textoBoton: 'Reintentar',
                        onBoton: _cargar,
                      ),
                    for (final f in _catalogo) _tarjeta(f),
                    if (_catalogo.isNotEmpty && !_sinConexion)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: BotonContorno(
                          texto: _cargandoMas ? 'Cargando…' : 'Cargar más frases',
                          icono: Icons.expand_more_rounded,
                          onPressed: _cargandoMas ? null : _cargarMas,
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _fraseDelDia(Frase f) => Tarjeta(
        degradado: C.degradadoTarjeta,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.wb_sunny_outlined, color: C.amarillo),
            const SizedBox(width: 8),
            const Expanded(
                child: Text('Frase del día', style: TextStyle(fontWeight: FontWeight.w700))),
            IconButton(
                tooltip: 'Actualizar frase',
                onPressed: _nuevaDelDia,
                icon: const Icon(Icons.refresh_rounded, color: C.lila)),
            _BotonFav(activo: _favoritos.contains('${f.id}'), onTap: () => _alternarFav(f)),
          ]),
          const SizedBox(height: 6),
          Text('"${f.texto}"',
              style: const TextStyle(fontSize: 17, height: 1.45, fontFamily: 'Poppins')),
          const SizedBox(height: 10),
          Text('— ${f.autor}', style: const TextStyle(color: C.cian)),
        ]),
      );

  Widget _tarjeta(Frase f) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Tarjeta(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.texto, style: const TextStyle(fontSize: 15, height: 1.4)),
                const SizedBox(height: 8),
                Text('— ${f.autor}', style: const TextStyle(color: C.cian, fontSize: 13)),
              ]),
            ),
            _BotonFav(activo: _favoritos.contains('${f.id}'), onTap: () => _alternarFav(f)),
          ]),
        ),
      );
}

class _BotonFav extends StatelessWidget {
  final bool activo;
  final VoidCallback onTap;
  const _BotonFav({required this.activo, required this.onTap});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: activo ? 'Quitar de favoritos' : 'Guardar en favoritos',
        onPressed: onTap,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: Icon(activo ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(activo), color: activo ? C.rosa : C.texto2),
        ),
      );
}
