/// Utilidades de texto para el contenido que llega de las APIs.
library;

/// Decodifica las entidades HTML que devuelve YouTube en los títulos
/// (por ejemplo `&#39;` → `'`).
String decodificarHtml(String s) {
  var r = s
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
  r = r.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final codigo = int.tryParse(m.group(1)!);
    return codigo == null ? m.group(0)! : String.fromCharCode(codigo);
  });
  return r;
}

/// Convierte la duración ISO 8601 de YouTube (PT1H5M20S) a segundos.
int duracionIso8601(String? iso) {
  if (iso == null) return 0;
  final m = RegExp(r'P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?').firstMatch(iso);
  if (m == null) return 0;
  int g(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
  return g(1) * 86400 + g(2) * 3600 + g(3) * 60 + g(4);
}

/// 330 → "5:30"; 3720 → "1:02:00".
String duracionTexto(int seg) {
  final h = seg ~/ 3600, m = (seg % 3600) ~/ 60, s = seg % 60;
  String d(int n) => n.toString().padLeft(2, '0');
  return h > 0 ? '$h:${d(m)}:${d(s)}' : '$m:${d(s)}';
}
