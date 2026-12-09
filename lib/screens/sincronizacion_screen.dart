import 'package:flutter/material.dart';

import '../config/env.dart';
import '../db/database_helper.dart';
import '../services/supabase_service.dart';
import '../services/sync_service.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import '../widgets/estados.dart';

/// Sincronización con la nube: estado real, cambios pendientes, errores,
/// botón para sincronizar y opción de generar datos de ejemplo simulados.
class SincronizacionScreen extends StatefulWidget {
  const SincronizacionScreen({super.key});

  @override
  State<SincronizacionScreen> createState() => _SincronizacionScreenState();
}

class _SincronizacionScreenState extends State<SincronizacionScreen> {
  final _sync = SyncService.instancia;
  bool _generando = false;

  Future<void> _sincronizar({bool reintentar = false}) async {
    final r = reintentar ? await _sync.reintentarErrores() : await _sync.sincronizar();
    if (!mounted) return;
    // Solo se informa éxito si realmente terminó bien.
    switch (r.fase) {
      case FaseSync.ok:
        snack(context, r.pendientes == 0 ? 'Todo sincronizado' : r.texto,
            icono: Icons.cloud_done_rounded, color: C.verde);
      case FaseSync.sinConexion:
        snack(context, 'Sin conexión: tus cambios siguen guardados en el celular',
            icono: Icons.cloud_off_rounded, color: C.amarillo);
      case FaseSync.desactivada:
        snack(context, 'La sincronización no está disponible en este modo',
            icono: Icons.info_outline_rounded);
      default:
        snack(context, r.mensaje ?? 'No se pudo sincronizar',
            icono: Icons.error_rounded, color: C.rojo);
    }
  }

  Future<void> _datosEjemplo() async {
    final ok = await confirmar(context,
        titulo: 'Generar datos de ejemplo',
        mensaje: 'Se crearán 35 días de mediciones y sesiones SIMULADAS para ver los '
            'gráficos. Podrás eliminarlas desde el Historial.',
        aceptar: 'Generar',
        peligro: false);
    if (!ok) return;
    setState(() => _generando = true);
    await DatabaseHelper.instancia.generarDatosEjemplo(Sesion.id);
    Sesion.avisarCambios();
    if (!mounted) return;
    setState(() => _generando = false);
    snack(context, 'Datos de ejemplo creados');
  }

  @override
  Widget build(BuildContext context) {
    final invitado = Sesion.esInvitado;
    return Scaffold(
      appBar: barra(context, 'Sincronización con la nube'),
      body: Fondo(
        child: ValueListenableBuilder<EstadoSync>(
          valueListenable: _sync.estado,
          builder: (_, e, __) => ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            children: [
              Center(
                child: IconoHalo(
                  switch (e.fase) {
                    FaseSync.ok => Icons.cloud_done_rounded,
                    FaseSync.sinConexion => Icons.cloud_off_rounded,
                    FaseSync.error => Icons.error_outline_rounded,
                    FaseSync.sincronizando => Icons.sync_rounded,
                    _ => Icons.cloud_queue_rounded,
                  },
                  color: switch (e.fase) {
                    FaseSync.ok => C.verde,
                    FaseSync.error => C.rojo,
                    FaseSync.sinConexion => C.amarillo,
                    _ => C.cian,
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text(e.texto, textAlign: TextAlign.center, style: T.subtitulo),
              const SizedBox(height: 4),
              Text(
                e.ultima == null
                    ? 'Aún no se sincroniza en esta sesión'
                    : 'Última sincronización: ${tiempoRelativo(e.ultima)}',
                textAlign: TextAlign.center,
                style: T.pequeno,
              ),
              const SizedBox(height: 20),
              if (!SupabaseService.disponible)
                const Aviso(
                    'La nube no está configurada: falta SUPABASE_URL y SUPABASE_ANON_KEY en .env.',
                    icono: Icons.cloud_off_rounded)
              else if (invitado)
                const Aviso(
                    'Estás en modo sin cuenta: los datos se guardan solo en este celular. '
                    'Crea una cuenta para sincronizarlos.',
                    icono: Icons.phone_android_rounded)
              else ...[
                Tarjeta(
                  child: Column(children: [
                    _fila('Cuenta', Sesion.usuario!.correo),
                    _fila('Cambios por subir', '${e.pendientes}'),
                    _fila('Cambios con error', '${e.conError}'),
                    _fila('Servidor', Uri.parse(Env.supabaseUrl).host),
                  ]),
                ),
                if (e.mensaje != null && e.fase != FaseSync.ok) ...[
                  const SizedBox(height: 12),
                  Aviso(e.mensaje!, icono: Icons.error_outline_rounded, color: C.rojo),
                ],
                const SizedBox(height: 20),
                BotonPildora(
                  texto: 'Sincronizar ahora',
                  icono: Icons.sync_rounded,
                  cargando: e.fase == FaseSync.sincronizando,
                  onPressed: _sincronizar,
                ),
                if (e.conError > 0) ...[
                  const SizedBox(height: 10),
                  BotonContorno(
                    texto: 'Reintentar cambios con error',
                    icono: Icons.replay_rounded,
                    onPressed: () => _sincronizar(reintentar: true),
                  ),
                ],
              ],
              const SizedBox(height: 24),
              const Text('¿Cómo funciona?', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const ItemCheck('Todo se guarda primero en el celular (SQLite): funciona sin internet.'),
              const ItemCheck('Con conexión, los cambios se suben a tu cuenta (Supabase).'),
              const ItemCheck('Si inicias sesión en otro celular, recuperas tus datos.'),
              const ItemCheck('Si hay conflicto, se conserva el cambio más reciente.'),
              const SizedBox(height: 24),
              BotonContorno(
                texto: _generando ? 'Generando…' : 'Generar datos de ejemplo (simulados)',
                icono: Icons.auto_graph_rounded,
                onPressed: _generando ? null : _datosEjemplo,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fila(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(k, style: T.cuerpo)),
          Flexible(
              child: Text(v,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
