import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/modelos.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';
import 'ayuda_screen.dart';
import 'configuracion_screen.dart';
import 'editar_perfil_screen.dart';
import 'mi_pulsera_screen.dart';
import 'notificaciones_screen.dart';
import 'preferencias_apoyo_screen.dart';
import 'privacidad_seguridad_screen.dart';
import 'progreso_screen.dart';
import 'sincronizacion_screen.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  Pulsera? _pulsera;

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
    if (!Sesion.activa) return;
    final p = await DatabaseHelper.instancia.obtenerPulsera(Sesion.id);
    if (mounted) setState(() => _pulsera = p);
  }

  Future<void> _ir(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    Sesion.avisarCambios();
  }

  /// Objetivos calculados con los datos de SQLite.
  Future<void> _objetivos() async {
    final db = DatabaseHelper.instancia;
    final n = DateTime.now();
    final desde = DateTime(n.year, n.month, n.day).subtract(const Duration(days: 6));
    final hasta = desde.add(const Duration(days: 7));
    final ses = await db.contarSesiones(Sesion.id, desde, hasta);
    final prom = await db.promedioNivel(Sesion.id, desde, hasta) ?? 0;
    final med = (await db.listarRegistros(Sesion.id, desde: desde, hasta: hasta)).length;
    if (!mounted) return;
    Widget obj(String t, double v, String det) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600))),
              Text(det, style: T.pequeno),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                  value: v.clamp(0, 1), minHeight: 8, color: C.cian, backgroundColor: C.borde),
            ),
          ]),
        );
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Mis objetivos de la semana', style: T.subtitulo),
              const SizedBox(height: 18),
              obj('Realizar 4 sesiones de calma', ses / 4, '$ses/4'),
              obj('Medir mi estrés 14 veces', med / 14, '$med/14'),
              obj('Mantener el estrés por debajo de 40', prom == 0 ? 0 : (40 / prom),
                  'Promedio ${prom.round()}'),
            ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = Sesion.usuario;
    if (u == null) return const SizedBox.shrink();
    final p = _pulsera;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Mi perfil'),
        actions: [
          IconButton(
            tooltip: 'Configuración',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _ir(const ConfiguracionScreen()),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Center(child: Avatar(u.inicial, tamano: 104)),
          const SizedBox(height: 12),
          Text(u.nombre, textAlign: TextAlign.center, style: T.titulo.copyWith(fontSize: 22)),
          Text(u.esInvitado ? 'Modo sin cuenta · solo este celular' : u.correo,
              textAlign: TextAlign.center, style: T.cuerpo),
          const SizedBox(height: 8),
          Center(child: IndicadorSync(onTap: () => _ir(const SincronizacionScreen()))),
          const SizedBox(height: 22),
          FilaOpcion(
              icono: Icons.person_outline_rounded,
              titulo: 'Editar perfil',
              onTap: () => _ir(const EditarPerfilScreen())),
          FilaOpcion(
              icono: Icons.track_changes_rounded,
              titulo: 'Mis objetivos',
              color: C.amarillo,
              onTap: _objetivos),
          FilaOpcion(
              icono: Icons.bar_chart_rounded,
              titulo: 'Datos de bienestar',
              color: C.morado,
              onTap: () => _ir(const Fondo(child: ProgresoScreen(atras: true)))),
          FilaOpcion(
            icono: Icons.watch_outlined,
            titulo: 'Mi pulsera',
            subtitulo: p == null ? null : (p.conectada ? 'Conectada' : 'Desconectada'),
            color: C.turquesa,
            onTap: () => _ir(const MiPulseraScreen()),
            trailing: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (p?.conectada ?? false) ? C.verde : C.texto3),
            ),
          ),
          FilaOpcion(
              icono: Icons.cloud_sync_outlined,
              titulo: 'Sincronización con la nube',
              color: C.cian,
              onTap: () => _ir(const SincronizacionScreen())),
          FilaOpcion(
              icono: Icons.tune_rounded,
              titulo: 'Preferencias',
              color: C.morado,
              onTap: () => _ir(const PreferenciasApoyoScreen())),
          FilaOpcion(
              icono: Icons.notifications_none_rounded,
              titulo: 'Notificaciones',
              color: C.azul,
              onTap: () => _ir(const NotificacionesScreen())),
          FilaOpcion(
              icono: Icons.lock_outline_rounded,
              titulo: 'Privacidad y datos',
              color: C.lila,
              onTap: () => _ir(const PrivacidadSeguridadScreen())),
          FilaOpcion(
              icono: Icons.help_outline_rounded,
              titulo: 'Ayuda y soporte',
              color: C.texto2,
              onTap: () => _ir(const AyudaScreen())),
          FilaOpcion(
            icono: Icons.logout_rounded,
            titulo: 'Cerrar sesión',
            color: C.rojo,
            colorTitulo: C.rojo,
            onTap: () => dialogoCerrarSesion(context),
          ),
        ],
      ),
    );
  }
}
