import 'package:flutter/material.dart';

import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'alertas_pulsera_screen.dart';
import 'ayuda_screen.dart';
import 'editar_perfil_screen.dart';
import 'mi_pulsera_screen.dart';
import 'notificaciones_screen.dart';
import 'preferencias_apoyo_screen.dart';
import 'privacidad_seguridad_screen.dart';
import 'sincronizacion_screen.dart';

/// Menú general de configuración.
class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Future<void> ir(Widget w) async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
      Sesion.avisarCambios();
    }

    return Scaffold(
      appBar: barra(context, 'Configuración'),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            FilaOpcion(
                icono: Icons.person_outline_rounded,
                titulo: 'Mi perfil',
                onTap: () => ir(const EditarPerfilScreen())),
            FilaOpcion(
                icono: Icons.watch_outlined,
                titulo: 'Pulsera Calmora',
                color: C.turquesa,
                onTap: () => ir(const MiPulseraScreen())),
            FilaOpcion(
                icono: Icons.notifications_active_outlined,
                titulo: 'Alertas de la pulsera',
                color: C.rosa,
                onTap: () => ir(const AlertasPulseraScreen())),
            FilaOpcion(
                icono: Icons.cloud_sync_outlined,
                titulo: 'Sincronización con la nube',
                color: C.cian,
                onTap: () => ir(const SincronizacionScreen())),
            FilaOpcion(
                icono: Icons.spa_outlined,
                titulo: 'Preferencias de apoyo',
                color: C.morado,
                onTap: () => ir(const PreferenciasApoyoScreen())),
            FilaOpcion(
                icono: Icons.notifications_none_rounded,
                titulo: 'Notificaciones',
                color: C.azul,
                onTap: () => ir(const NotificacionesScreen())),
            FilaOpcion(
                icono: Icons.lock_outline_rounded,
                titulo: 'Privacidad y seguridad',
                color: C.lila,
                onTap: () => ir(const PrivacidadSeguridadScreen())),
            FilaOpcion(
                icono: Icons.help_outline_rounded,
                titulo: 'Ayuda y soporte',
                color: C.texto2,
                onTap: () => ir(const AyudaScreen())),
            FilaOpcion(
              icono: Icons.logout_rounded,
              titulo: 'Cerrar sesión',
              color: C.rojo,
              colorTitulo: C.rojo,
              onTap: () => dialogoCerrarSesion(context),
            ),
          ],
        ),
      ),
    );
  }
}
