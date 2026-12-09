import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/modelos.dart';

/// Error HTTP con un mensaje listo para mostrar.
class ApiException implements Exception {
  final int? codigo;
  final String mensaje;
  const ApiException(this.mensaje, {this.codigo});
  @override
  String toString() => mensaje;
}

/// Consumo de la API REST de frases con el paquete http.
///
///   GET https://dummyjson.com/quotes?limit=&skip=
///   GET https://dummyjson.com/quotes/random
///
/// Esta clase solo hace las peticiones. El filtrado, la caché local y las
/// frases de respaldo están en QuotesService.
class ApiService {
  ApiService._();
  static final ApiService instancia = ApiService._();

  static const base = 'https://dummyjson.com/quotes';
  static const _timeout = Duration(seconds: 8);

  Future<dynamic> _get(Uri uri) async {
    final r = await http.get(uri, headers: {'Accept': 'application/json'}).timeout(_timeout);
    if (r.statusCode == 429) {
      throw ApiException('Demasiadas peticiones, espera un momento', codigo: 429);
    }
    if (r.statusCode >= 500) {
      throw ApiException('El servidor de frases no responde', codigo: r.statusCode);
    }
    if (r.statusCode != 200) {
      throw ApiException('Error HTTP ${r.statusCode}', codigo: r.statusCode);
    }
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  /// GET /quotes?limit=N&skip=M
  Future<({List<Frase> frases, int total})> listarFrases(
      {int limit = 30, int skip = 0}) async {
    final json = await _get(Uri.parse('$base?limit=$limit&skip=$skip')) as Map<String, dynamic>;
    final frases = (json['quotes'] as List)
        .map((e) => Frase.fromJson(e as Map<String, dynamic>))
        .where((f) => f.texto.isNotEmpty)
        .toList();
    return (frases: frases, total: (json['total'] as num?)?.toInt() ?? 1454);
  }

  /// GET /quotes/random
  Future<Frase> fraseAleatoria() async {
    final json = await _get(Uri.parse('$base/random')) as Map<String, dynamic>;
    return Frase.fromJson(json);
  }
}
