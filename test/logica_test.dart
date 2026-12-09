// Pruebas unitarias de la lógica que no necesita celular ni internet.
// Ejecutar: flutter test
import 'package:calmora/models/bienestar.dart';
import 'package:calmora/models/modelos.dart';
import 'package:calmora/services/quotes_service.dart';
import 'package:calmora/utils/texto.dart';
import 'package:calmora/utils/uuid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Estado de estrés (simulado)', () {
    test('clasificación por nivel', () {
      expect(estadoDeNivel(0), 'Tranquilo');
      expect(estadoDeNivel(34), 'Tranquilo');
      expect(estadoDeNivel(35), 'Moderado');
      expect(estadoDeNivel(64), 'Moderado');
      expect(estadoDeNivel(65), 'Alto');
      expect(estadoDeNivel(100), 'Alto');
    });
  });

  group('UUID', () {
    test('formato v4 y sin repetidos', () {
      final ids = List.generate(500, (_) => uuidV4());
      final v4 = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
      expect(ids.every(v4.hasMatch), isTrue);
      expect(ids.toSet().length, ids.length);
    });
  });

  group('Utilidades de texto', () {
    test('duración ISO 8601 de YouTube', () {
      expect(duracionIso8601('PT5M20S'), 320);
      expect(duracionIso8601('PT1H2M'), 3720);
      expect(duracionIso8601('PT45S'), 45);
      expect(duracionTexto(320), '5:20');
      expect(duracionTexto(3720), '1:02:00');
    });

    test('entidades HTML en títulos', () {
      expect(decodificarHtml('Tips &amp; trucos: &quot;calma&quot; &#39;ya&#39;'),
          'Tips & trucos: "calma" \'ya\'');
    });
  });

  group('Filtro de frases (DummyJSON)', () {
    test('acepta frases de calma y rechaza temas no aptos', () {
      expect(
          QuotesService.esApropiada(const Frase(
              id: 1, texto: 'Keep calm and take one step at a time.', autor: 'A')),
          isTrue);
      expect(
          QuotesService.esApropiada(
              const Frase(id: 2, texto: 'War is the father of all things.', autor: 'B')),
          isFalse);
    });
  });

  group('Modelos ↔ Map (SQLite)', () {
    test('EntradaDiario', () {
      final e = EntradaDiario(
          usuarioId: 1,
          emocion: 'Ansioso',
          intensidad: 4,
          motivo: 'Exámenes',
          descripcion: 'Mañana tengo examen',
          fecha: DateTime(2026, 12, 8, 10, 30));
      final copia = EntradaDiario.fromMap({...e.toMap(), 'id': 7});
      expect(copia.id, 7);
      expect(copia.emocion, 'Ansioso');
      expect(copia.intensidad, 4);
      expect(copia.fecha, e.fecha);
    });

    test('ActividadAgenda guarda la fecha como YYYY-MM-DD', () {
      final a = ActividadAgenda(
          usuarioId: 1,
          titulo: 'Examen de BD',
          tipo: 'Examen',
          fechaEvento: DateTime(2026, 12, 15),
          hora: '09:30',
          prioridad: 'Alta');
      expect(a.toMap()['fecha_evento'], '2026-12-15');
      expect(a.momento, DateTime(2026, 12, 15, 9, 30));
      expect(ActividadAgenda.fromMap({...a.toMap(), 'id': 1}).completado, isFalse);
    });

    test('Pulsera incluye la configuración de alertas', () {
      final p = const Pulsera(usuarioId: 1).copyWith(umbralAlerta: 80, alertaVibracion: false);
      final m = p.toMap();
      expect(m['umbral_alerta'], 80);
      expect(m['alerta_vibracion'], 0);
      expect(Pulsera.fromMap(m).umbralAlerta, 80);
    });

    test('Usuario ya no tiene contraseña', () {
      const u = Usuario(nombre: 'Naomi', correo: 'n@x.pe', creado: '2026-12-08', remoteId: 'abc');
      expect(u.toMap().containsKey('password'), isFalse);
      expect(u.esInvitado, isFalse);
    });
  });

  group('Respuestas de APIs', () {
    test('YouTube search.list', () {
      final v = VideoYouTube.desdeBusqueda({
        'id': {'videoId': 'abc123'},
        'snippet': {
          'title': 'Respira &amp; calma',
          'channelTitle': 'Canal',
          'description': 'desc',
          'thumbnails': {
            'high': {'url': 'https://i.ytimg.com/vi/abc123/hq.jpg'}
          },
        },
      });
      expect(v.id, 'abc123');
      expect(v.titulo, 'Respira & calma');
      expect(v.url, 'https://www.youtube.com/watch?v=abc123');
      expect(v.conDetalles(duracionSeg: 330).duracion, '5:30');
    });

    test('Jamendo tracks', () {
      final p = PistaMusica.desdeJamendo({
        'id': '123',
        'name': 'Ocean',
        'artist_name': 'Artista',
        'duration': 200,
        'album_image': 'https://img/1.jpg',
        'audio': 'https://mp3/1.mp3',
      });
      expect(p.id, 'jamendo:123');
      expect(p.duracion, '3:20');
      expect(p.local, isFalse);
    });
  });
}
