import 'dart:async';

import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/bienestar.dart';
import '../models/modelos.dart';
import '../repositories/bienestar_repository.dart';
import '../services/notification_service.dart';
import '../services/quotes_service.dart';
import '../services/recommendation_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/dibujos.dart';
import '../widgets/estados.dart';
import 'agenda_screen.dart';
import 'bienestar_tab.dart';
import 'centro_notificaciones_screen.dart';
import 'diario_form_screen.dart';
import 'evaluacion_antes_screen.dart';
import 'herramientas_tab.dart';
import 'medicion_screen.dart';
import 'mi_pulsera_screen.dart';
import 'perfil_screen.dart';
import 'progreso_tab.dart';
import 'sincronizacion_screen.dart';

/// Contenedor principal con 5 pestañas:
/// Inicio · Herramientas · Bienestar · Progreso · Perfil.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        _InicioTab(irA: (i) => setState(() => _tab = i)),
        const HerramientasTab(),
        const BienestarTab(),
        const ProgresoTab(),
        const Fondo(child: PerfilScreen()),
      ]),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: C.tarjeta,
          indicatorColor: alfa(C.cian, .16),
          iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              color: s.contains(WidgetState.selected) ? C.cian : C.texto3)),
          labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontSize: 11.5,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? C.cian : C.texto3)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          height: 68,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Inicio'),
            NavigationDestination(icon: Icon(Icons.spa_outlined), label: 'Herramientas'),
            NavigationDestination(icon: Icon(Icons.favorite_border_rounded), label: 'Bienestar'),
            NavigationDestination(icon: Icon(Icons.insights_rounded), label: 'Progreso'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), label: 'Perfil'),
          ],
        ),
      ),
    );
  }
}

/// Dashboard principal: todo se lee de SQLite (y de la API de frases).
class _InicioTab extends StatefulWidget {
  final ValueChanged<int> irA;
  const _InicioTab({required this.irA});

  @override
  State<_InicioTab> createState() => _InicioTabState();
}

class _InicioTabState extends State<_InicioTab> {
  final _db = DatabaseHelper.instancia;
  RegistroEstres? _ultimo;
  Pulsera? _pulsera;
  EntradaDiario? _animo;
  List<ActividadAgenda> _proximas = [];
  List<Recomendacion> _recomendaciones = [];
  double? _promSemana;
  int _sesionesSemana = 0;
  bool _cargando = true;

  Frase? _frase;
  bool _fraseOffline = false;
  bool _cargandoFrase = true;

  @override
  void initState() {
    super.initState();
    Sesion.cambios.addListener(_cargar);
    _cargar();
    _cargarFrase();
    unawaited(NotificationService.instancia.revisar());
  }

  @override
  void dispose() {
    Sesion.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    if (!Sesion.activa) return;
    final id = Sesion.id;
    final n = DateTime.now();
    final hoy = DateTime(n.year, n.month, n.day);
    final desde = hoy.subtract(const Duration(days: 6));
    final hasta = hoy.add(const Duration(days: 1));

    final ultimo = await _db.ultimoRegistro(id);
    final pulsera = await _db.obtenerPulsera(id);
    final diario = await _db.listarDiario(id);
    final proximas = await AgendaRepository.instancia.proximas();
    final rec = await RecommendationService.instancia.calcular();
    final prom = await _db.promedioNivel(id, desde, hasta);
    final ses = await _db.contarSesiones(id, desde, hasta);
    if (!mounted) return;
    setState(() {
      _ultimo = ultimo;
      _pulsera = pulsera;
      _animo = diario.isNotEmpty && n.difference(diario.first.fecha).inHours < 24
          ? diario.first
          : null;
      _proximas = proximas;
      _recomendaciones = rec.lista.take(2).toList();
      _promSemana = prom;
      _sesionesSemana = ses;
      _cargando = false;
    });
  }

  /// GET https://dummyjson.com/quotes/random (filtrada y en caché por día).
  Future<void> _cargarFrase({bool nueva = false}) async {
    setState(() => _cargandoFrase = true);
    final r = await QuotesService.instancia.fraseDelDia(nueva: nueva);
    if (!mounted) return;
    setState(() {
      _frase = r.frase;
      _fraseOffline = r.sinConexion;
      _cargandoFrase = false;
    });
  }

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    Sesion.avisarCambios();
  }

  String get _saludo {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final u = Sesion.usuario;
    if (u == null) return const SizedBox.shrink();
    final estado = _ultimo?.estado ?? 'Sin datos';

    return Fondo(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator.adaptive(
          color: C.cian,
          onRefresh: () async {
            await _cargar();
            await _cargarFrase();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              // ----------------------------------------------- Saludo
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$_saludo,', style: T.cuerpo),
                    Text('${u.primerNombre} 👋', style: T.titulo),
                  ]),
                ),
                _Campana(onTap: () => _abrir(const CentroNotificacionesScreen())),
              ]),
              const SizedBox(height: 6),
              IndicadorSync(onTap: () => _abrir(const SincronizacionScreen())),
              const SizedBox(height: 14),

              // ----------------------------------- Ánimo de hoy (diario)
              Tarjeta(
                onTap: () => _abrir(DiarioFormScreen(entrada: _animo)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Text(_animo?.emoji ?? '📝', style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Estado de ánimo de hoy',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      Text(
                        _animo == null
                            ? '¿Cómo te sientes? Toca para registrarlo'
                            : '${_animo!.emocion} · intensidad ${_animo!.intensidad}/5',
                        style: T.pequeno,
                      ),
                    ]),
                  ),
                  const Text('›', style: TextStyle(fontSize: 26, color: C.texto3)),
                ]),
              ),
              const SizedBox(height: 12),

              // ---------------------------------- Nivel de estrés actual
              Tarjeta(
                degradado: C.degradadoTarjeta,
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                onTap: () => widget.irA(3),
                child: Column(children: [
                  MedidorSemicircular(
                    nivel: _ultimo?.nivel ?? 0,
                    ancho: 210,
                    centro: Carita(
                        animo: animoDeEstado(estado),
                        tamano: 46,
                        color: _ultimo == null ? C.texto2 : C.estado(estado)),
                  ),
                  const SizedBox(height: 6),
                  const Text('Tu nivel de estrés (simulado)', style: TextStyle(color: C.lila)),
                  Text(estado, style: T.titulo.copyWith(fontSize: 28)),
                  if (_ultimo != null)
                    Text('${_ultimo!.nivel}/100 · ${tiempoRelativo(_ultimo!.fecha)}',
                        style: TextStyle(color: alfa(C.lila, .8), fontSize: 12.5)),
                  const SizedBox(height: 14),
                  BotonPildora(
                    texto: 'Medir mi estrés',
                    icono: Icons.monitor_heart_outlined,
                    onPressed: () => _abrir(const MedicionScreen()),
                  ),
                ]),
              ),
              const SizedBox(height: 12),

              // ------------------------------------------------ Pulsera
              if (_pulsera != null)
                Tarjeta(
                  onTap: () => _abrir(const MiPulseraScreen()),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(children: [
                    const SizedBox(
                        width: 50,
                        height: 50,
                        child: PulseraIlustracion(tamano: 46, brillo: false)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Calmora Band · simulada',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          _pulsera!.conectada
                              ? 'Conectada · batería ${_pulsera!.bateria} %'
                              : 'Desconectada · toca para vincular',
                          style: TextStyle(
                              fontSize: 12.5,
                              color: _pulsera!.conectada ? C.verde : C.texto3),
                        ),
                      ]),
                    ),
                    if (_pulsera!.conectada)
                      Icon(
                        _pulsera!.bateria > 60
                            ? Icons.battery_full_rounded
                            : _pulsera!.bateria > 25
                                ? Icons.battery_5_bar_rounded
                                : Icons.battery_alert_rounded,
                        color: _pulsera!.bateria > 25 ? C.verde : C.rojo,
                      ),
                  ]),
                ),
              const SizedBox(height: 18),

              // --------------------------------------- Recomendaciones
              const _Titulo('Recomendado para ti'),
              if (_cargando)
                const Skeleton(alto: 64, radio: 18)
              else
                for (final r in _recomendaciones)
                  FilaOpcion(
                    icono: r.icono,
                    color: r.color,
                    titulo: r.titulo,
                    subtitulo: r.motivo,
                    destacada: r.principal,
                    onTap: () => _abrir(EvaluacionAntesScreen(tipo: r.tipo)),
                  ),
              const SizedBox(height: 8),

              // -------------------------------------- Accesos rápidos
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.5,
                children: [
                  _acceso(Icons.spa_outlined, 'Herramientas', C.cian, () => widget.irA(1)),
                  _acceso(Icons.book_outlined, 'Mi diario', C.morado, () => widget.irA(2)),
                  _acceso(Icons.event_note_rounded, 'Agenda', C.amarillo,
                      () => _abrir(const AgendaScreen())),
                  _acceso(Icons.insights_rounded, 'Progreso', C.azul, () => widget.irA(3)),
                ],
              ),
              const SizedBox(height: 18),

              // --------------------------------- Próximas actividades
              _Titulo('Próximas actividades',
                  accion: 'Ver agenda', onAccion: () => _abrir(const AgendaScreen())),
              if (!_cargando && _proximas.isEmpty)
                Tarjeta(
                  onTap: () => _abrir(const AgendaScreen()),
                  child: const Row(children: [
                    IconoCaja(Icons.event_available_rounded, color: C.verde),
                    SizedBox(width: 12),
                    Expanded(
                        child: Text('No tienes pendientes próximos. Toca para agregar uno.',
                            style: T.cuerpo)),
                  ]),
                ),
              for (final a in _proximas)
                FilaOpcion(
                  icono: iconoActividad(a.tipo),
                  color: colorPrioridad(a.prioridad),
                  titulo: a.titulo,
                  subtitulo:
                      '${a.tipo} · ${fechaGrupo(a.fechaEvento)}${a.hora.isEmpty ? '' : ' · ${a.hora}'}',
                  onTap: () => _abrir(const AgendaScreen()),
                ),
              const SizedBox(height: 8),

              // ---------------------------------------- Resumen semanal
              const _Titulo('Tu semana'),
              Row(children: [
                Expanded(
                  child: _dato(
                    Icons.speed_rounded,
                    _promSemana == null ? '—' : '${_promSemana!.round()}',
                    'Estrés promedio',
                    _promSemana == null ? C.texto2 : C.estado(estadoDeNivel(_promSemana!.round())),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: _dato(Icons.self_improvement_rounded, '$_sesionesSemana',
                        'Sesiones de calma', C.turquesa)),
              ]),
              const SizedBox(height: 18),

              // ---------------------------------- Frase del día (API)
              Tarjeta(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.format_quote_rounded, color: C.morado),
                    const SizedBox(width: 6),
                    const Expanded(
                        child: Text('Frase del día',
                            style: TextStyle(fontWeight: FontWeight.w700))),
                    IconButton(
                      tooltip: 'Otra frase',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.refresh_rounded, color: C.texto2, size: 20),
                      onPressed: _cargandoFrase ? null : () => _cargarFrase(nueva: true),
                    ),
                  ]),
                  if (_cargandoFrase) ...[
                    const Skeleton(alto: 14),
                    const SizedBox(height: 8),
                    const Skeleton(alto: 14, ancho: 180),
                  ] else if (_frase != null) ...[
                    Text('"${_frase!.texto}"', style: const TextStyle(fontSize: 15, height: 1.4)),
                    const SizedBox(height: 6),
                    Text('— ${_frase!.autor}',
                        style: const TextStyle(color: C.cian, fontSize: 13)),
                    if (_fraseOffline) ...[
                      const SizedBox(height: 8),
                      const Text('Sin conexión: frase guardada en el celular.',
                          style: TextStyle(color: C.amarillo, fontSize: 12)),
                    ],
                  ],
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _acceso(IconData icono, String texto, Color color, VoidCallback onTap) => Tarjeta(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        radio: 18,
        child: Row(children: [
          IconoCaja(icono, color: color, tamano: 38),
          const SizedBox(width: 10),
          Expanded(
              child: Text(texto,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
        ]),
      );

  Widget _dato(IconData icono, String valor, String etiqueta, Color color) => Tarjeta(
        child: Row(children: [
          IconoCaja(icono, color: color, tamano: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(valor, style: T.subtitulo.copyWith(color: color)),
              Text(etiqueta, style: T.pequeno),
            ]),
          ),
        ]),
      );
}

class _Titulo extends StatelessWidget {
  final String texto;
  final String? accion;
  final VoidCallback? onAccion;
  const _Titulo(this.texto, {this.accion, this.onAccion});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Expanded(child: Text(texto, style: T.subtitulo.copyWith(fontSize: 16))),
          if (accion != null)
            TextButton(
                onPressed: onAccion,
                child: Text(accion!, style: const TextStyle(color: C.cian, fontSize: 13))),
        ]),
      );
}

/// Campana con el número de notificaciones sin leer.
class _Campana extends StatelessWidget {
  final VoidCallback onTap;
  const _Campana({required this.onTap});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: NotificationService.instancia.noLeidas,
        builder: (_, n, __) => IconButton(
          tooltip: 'Notificaciones',
          onPressed: onTap,
          icon: Badge(
            isLabelVisible: n > 0,
            label: Text('$n'),
            backgroundColor: C.rosa,
            child: const Icon(Icons.notifications_none_rounded, size: 28),
          ),
        ),
      );
}

IconData iconoActividad(String tipo) => switch (tipo) {
      'Examen' => Icons.quiz_outlined,
      'Tarea' => Icons.assignment_outlined,
      'Exposición' => Icons.co_present_outlined,
      'Entrega de proyecto' => Icons.rocket_launch_outlined,
      'Horario de estudio' => Icons.menu_book_rounded,
      _ => Icons.self_improvement_rounded,
    };

Color colorPrioridad(String p) => switch (p) {
      'Alta' => C.rosa,
      'Media' => C.amarillo,
      _ => C.verde,
    };
