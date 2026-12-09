import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/comunes.dart';

class AyudaScreen extends StatelessWidget {
  const AyudaScreen({super.key});

  static const _faq = [
    ('¿Cómo mide Calmora mi estrés?',
        'En esta versión la pulsera es SIMULADA: el nivel de 0 a 100, la batería y la '
            'conexión se generan al azar. Calmora no es un dispositivo médico.'),
    ('¿Dónde se guardan mis datos?',
        'Primero en tu celular (SQLite), así la app funciona sin internet. Con conexión '
            'se sincronizan con tu cuenta en la nube (Supabase), protegida para que solo tú '
            'puedas verlos. En modo invitado se quedan solo en el celular.'),
    ('¿Puedo usar mi cuenta en otro celular?',
        'Sí. Inicia sesión con el mismo correo y se descargarán tu historial, diario, '
            'agenda, favoritos y preferencias.'),
    ('¿Qué hago si mi nivel es alto?',
        'Sigue la recomendación personalizada: respiración 4-7-8, música o vibración calmante.'),
    ('¿Puedo borrar mi información?',
        'Sí, desde Privacidad y seguridad › Eliminar mis datos.'),
  ];

  static const _guias = [
    ('Medir tu estrés', 'Inicio › Medir mi estrés. Mantén la pulsera puesta 4 segundos.'),
    ('Hacer una sesión', 'Elige una opción de apoyo, evalúa cómo te sientes antes y después.'),
    ('Ver tu progreso', 'Pestaña Progreso: promedio, sesiones y cambio frente al periodo anterior.'),
    ('Editar el historial', 'Progreso › Historial: + para agregar, lápiz para editar, desliza para eliminar.'),
    ('Diario y agenda', 'Pestaña Bienestar: registra cómo te sientes y tus exámenes o tareas.'),
  ];

  void _reportar(BuildContext context) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(22, 0, 22, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Reportar un problema', style: T.subtitulo),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            maxLines: 4,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Describe qué pasó...'),
          ),
          const SizedBox(height: 16),
          BotonPildora(
            texto: 'Enviar',
            onPressed: () {
              if (ctrl.text.trim().length < 5) return;
              Navigator.pop(ctx);
              snack(context, 'Enviado. ¡Gracias por tu reporte!');
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra(context, 'Ayuda y soporte'),
      body: Fondo(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            const Text('Preguntas frecuentes',
                style: TextStyle(color: C.cian, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Tarjeta(
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: Column(children: [
                  for (final (p, r) in _faq)
                    ExpansionTile(
                      leading: const Icon(Icons.help_outline_rounded, color: C.cian),
                      title: Text(p, style: const TextStyle(fontSize: 14.5)),
                      iconColor: C.cian,
                      collapsedIconColor: C.texto3,
                      childrenPadding: const EdgeInsets.fromLTRB(56, 0, 16, 14),
                      children: [Text(r, style: T.cuerpo)],
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 18),
            FilaOpcion(
              icono: Icons.menu_book_outlined,
              titulo: 'Guías de uso',
              color: C.morado,
              onTap: () => showModalBottomSheet(
                context: context,
                builder: (_) => ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
                  children: [
                    const Text('Guías de uso', style: T.subtitulo),
                    const SizedBox(height: 12),
                    for (final (t, d) in _guias)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.check_circle_outline, color: C.cian),
                        title: Text(t),
                        subtitle: Text(d, style: T.pequeno),
                      ),
                  ],
                ),
              ),
            ),
            FilaOpcion(
                icono: Icons.chat_bubble_outline_rounded,
                titulo: 'Reportar un problema',
                color: C.amarillo,
                onTap: () => _reportar(context)),
            const FilaOpcion(
              icono: Icons.mail_outline_rounded,
              titulo: 'Contacto',
              subtitulo: 'soporte@calmora.app',
              color: C.azul,
            ),
          ],
        ),
      ),
    );
  }
}
