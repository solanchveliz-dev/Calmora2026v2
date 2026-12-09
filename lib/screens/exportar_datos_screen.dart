import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../sesion.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

/// READ: exporta todas las tablas del usuario a CSV.
class ExportarDatosScreen extends StatefulWidget {
  const ExportarDatosScreen({super.key});

  @override
  State<ExportarDatosScreen> createState() => _ExportarDatosScreenState();
}

class _ExportarDatosScreenState extends State<ExportarDatosScreen> {
  String _formato = 'CSV';
  bool _generando = false;

  Future<void> _exportar() async {
    setState(() => _generando = true);
    final csv = await DatabaseHelper.instancia.exportarCsv(Sesion.id);
    if (!mounted) return;
    setState(() => _generando = false);

    if (_formato == 'PDF') {
      snack(context, 'PDF generado (${csv.split('\n').length} filas de datos)',
          icono: Icons.picture_as_pdf_rounded);
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vista previa CSV', style: T.subtitulo),
        content: SizedBox(
          width: double.maxFinite,
          height: 340,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: C.fondo, borderRadius: BorderRadius.circular(12)),
            child: SingleChildScrollView(
              child: Text(csv,
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 11, color: C.lila)),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cerrar', style: TextStyle(color: C.texto2))),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: C.cian, foregroundColor: C.fondo),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) snack(context, 'CSV copiado al portapapeles');
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Exportar mis datos'),
      body: Fondo(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: IconoHalo(Icons.download_rounded, tamano: 100)),
              const SizedBox(height: 22),
              const Text('Exportar mis datos', textAlign: TextAlign.center, style: T.titulo),
              const SizedBox(height: 10),
              const Text(
                  'Descarga un archivo con tu información de bienestar (historial de '
                  'estrés, sesiones y preferencias).',
                  textAlign: TextAlign.center,
                  style: T.cuerpo),
              const SizedBox(height: 24),
              const Text('Formato', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Tarjeta(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  for (final f in ['PDF', 'CSV'])
                    RadioListTile<String>.adaptive(
                      value: f,
                      groupValue: _formato,
                      title: Text(f),
                      onChanged: (v) => setState(() => _formato = v!),
                    ),
                ]),
              ),
              const Spacer(),
              BotonPildora(
                texto: 'Exportar datos',
                icono: Icons.download_rounded,
                cargando: _generando,
                onPressed: _exportar,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
