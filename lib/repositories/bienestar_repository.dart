import '../db/database_helper.dart';
import '../models/bienestar.dart';
import '../models/modelos.dart';
import '../sesion.dart';

/// Repositorios: las pantallas los usan para no repetir lógica de datos.
/// Todos escriben primero en SQLite; DatabaseHelper encola la operación y
/// SyncService la sube a Supabase cuando hay internet.

class DiarioRepository {
  DiarioRepository._();
  static final instancia = DiarioRepository._();
  final _db = DatabaseHelper.instancia;

  Future<List<EntradaDiario>> listar({String? emocion}) =>
      _db.listarDiario(Sesion.id, emocion: emocion);

  Future<void> guardar(EntradaDiario e) async {
    e.id == null ? await _db.insertarDiario(e) : await _db.actualizarDiario(e);
    Sesion.avisarCambios();
  }

  Future<void> eliminar(int id) async {
    await _db.eliminarDiario(id);
    Sesion.avisarCambios();
  }
}

class AgendaRepository {
  AgendaRepository._();
  static final instancia = AgendaRepository._();
  final _db = DatabaseHelper.instancia;

  Future<List<ActividadAgenda>> listar({DateTime? desde, DateTime? hasta, String? tipo}) =>
      _db.listarActividades(Sesion.id, desde: desde, hasta: hasta, tipo: tipo);

  Future<List<ActividadAgenda>> proximas({int limite = 3}) =>
      _db.proximasActividades(Sesion.id, limite: limite);

  Future<void> guardar(ActividadAgenda a) async {
    a.id == null ? await _db.insertarActividad(a) : await _db.actualizarActividad(a);
    Sesion.avisarCambios();
  }

  Future<void> alternarCompletado(ActividadAgenda a) async {
    await _db.actualizarActividad(a.copyWith(completado: !a.completado));
    Sesion.avisarCambios();
  }

  Future<void> eliminar(int id) async {
    await _db.eliminarActividad(id);
    Sesion.avisarCambios();
  }
}

class FavoritosRepository {
  FavoritosRepository._();
  static final instancia = FavoritosRepository._();
  final _db = DatabaseHelper.instancia;

  Future<List<Favorito>> listar({String? tipo}) => _db.listarFavoritos(Sesion.id, tipo: tipo);

  Future<Set<String>> ids(String tipo) => _db.idsFavoritos(Sesion.id, tipo);

  /// Agrega o quita. Devuelve true si quedó como favorito.
  Future<bool> alternar(Favorito f, {required bool esFavorito}) async {
    if (esFavorito) {
      await _db.eliminarFavoritoRecurso(Sesion.id, f.tipoRecurso, f.recursoId);
    } else {
      await _db.insertarFavorito(f);
    }
    Sesion.avisarCambios();
    return !esFavorito;
  }

  Future<void> eliminar(int id) async {
    await _db.eliminarFavorito(id);
    Sesion.avisarCambios();
  }

  static Favorito deFrase(Frase f) => Favorito(
        usuarioId: Sesion.id,
        tipoRecurso: 'frase',
        recursoId: '${f.id}',
        titulo: f.texto,
        subtitulo: f.autor,
        fecha: DateTime.now(),
      );

  static Favorito deVideo(VideoYouTube v) => Favorito(
        usuarioId: Sesion.id,
        tipoRecurso: 'video',
        recursoId: v.id,
        titulo: v.titulo,
        subtitulo: v.canal,
        imagenUrl: v.miniatura,
        url: v.url,
        fecha: DateTime.now(),
      );

  static Favorito dePista(PistaMusica p) => Favorito(
        usuarioId: Sesion.id,
        tipoRecurso: 'musica',
        recursoId: p.id,
        titulo: p.titulo,
        subtitulo: p.artista,
        imagenUrl: p.portada,
        url: p.audio,
        fecha: DateTime.now(),
      );
}
