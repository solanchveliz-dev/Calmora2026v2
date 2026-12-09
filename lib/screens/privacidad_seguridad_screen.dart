import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/comunes.dart';
import 'consentimiento_screen.dart';
import 'eliminar_datos_screen.dart';
import 'exportar_datos_screen.dart';
import 'permisos_detalle_screen.dart';
import 'privacidad_datos_screen.dart';

class PrivacidadSeguridadScreen extends StatelessWidget {
  const PrivacidadSeguridadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void ir(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: barra(context, 'Privacidad y seguridad'),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            FilaOpcion(
                icono: Icons.shield_outlined,
                titulo: 'Permisos de la app',
                onTap: () => ir(const PermisosDetalleScreen())),
            FilaOpcion(
                icono: Icons.lock_outline_rounded,
                titulo: 'Privacidad de datos',
                color: C.lila,
                onTap: () => ir(const PrivacidadDatosScreen())),
            FilaOpcion(
                icono: Icons.description_outlined,
                titulo: 'Consentimiento',
                color: C.morado,
                onTap: () => ir(const ConsentimientoScreen())),
            FilaOpcion(
                icono: Icons.download_rounded,
                titulo: 'Exportar mis datos',
                color: C.azul,
                onTap: () => ir(const ExportarDatosScreen())),
            FilaOpcion(
                icono: Icons.delete_outline_rounded,
                titulo: 'Eliminar mis datos',
                color: C.rojo,
                colorTitulo: C.rojo,
                onTap: () => ir(const EliminarDatosScreen())),
          ],
        ),
      ),
    );
  }
}
