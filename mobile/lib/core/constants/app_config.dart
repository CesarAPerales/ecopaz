import 'package:flutter/foundation.dart' show kIsWeb;

/// Configuración general de la app.
///
/// La URL del backend se puede cambiar al compilar:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000
///
/// Si no se indica: en Chrome usa `localhost:3000`; en el emulador de Android
/// usa `10.0.2.2:3000` (así ve el emulador el `localhost` de tu computadora).
class AppConfig {
  AppConfig._();

  static const String _apiOverride = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_apiOverride.isNotEmpty) return _apiOverride;
    return kIsWeb ? 'http://localhost:3000' : 'http://10.0.2.2:3000';
  }

  static const Duration requestTimeout = Duration(seconds: 12);

  /// Tiempo mínimo que se muestra la pantalla de bienvenida.
  static const Duration splashDuration = Duration(milliseconds: 2400);
}
