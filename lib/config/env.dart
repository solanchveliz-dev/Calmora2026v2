/// Configuración leída en tiempo de compilación con
/// `flutter run --dart-define-from-file=.env`.
///
/// IMPORTANTE: todo lo que se compila dentro de un APK puede extraerse.
/// Aquí solo deben ir claves PÚBLICAS (la anon key de Supabase protegida con
/// RLS, una API key de YouTube restringida y el client_id de Jamendo).
/// Nunca pongas la clave service_role de Supabase en la app.
class Env {
  Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const youtubeApiKey = String.fromEnvironment('YOUTUBE_API_KEY');

  /// Huella SHA-1 del certificado de firma (solo si restringiste la API key
  /// de YouTube a "Apps de Android" en Google Cloud). Formato: AB:CD:... o ABCD...
  static const youtubeAndroidCert = String.fromEnvironment('YOUTUBE_ANDROID_CERT');

  /// Si es "true", los videos se piden a la Edge Function `youtube` de Supabase
  /// (la API key queda en el servidor y no dentro del APK).
  static const youtubeViaSupabase =
      String.fromEnvironment('YOUTUBE_VIA_SUPABASE') == 'true';

  static const jamendoClientId = String.fromEnvironment('JAMENDO_CLIENT_ID');

  static const paqueteAndroid = 'pe.edu.tecsup.calmora';

  static bool get supabaseConfigurado =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  static bool get youtubeConfigurado =>
      youtubeViaSupabase ? supabaseConfigurado : youtubeApiKey.isNotEmpty;

  static bool get jamendoConfigurado => jamendoClientId.isNotEmpty;
}
