/// Datos geográficos de la ciudad de La Paz (Bolivia).
/// Los reportes de basura SOLO se permiten dentro de estos límites
/// (el backend valida exactamente los mismos valores).
class LaPaz {
  LaPaz._();

  static const String name = 'La Paz';

  static const double centerLat = -16.4955;
  static const double centerLng = -68.1336;

  static const double south = -16.60;
  static const double north = -16.42;
  static const double west = -68.22;
  static const double east = -68.08;

  /// Macrodistritos (mismos nombres que usa el backend).
  static const List<String> zones = [
    'Centro',
    'Cotahuma',
    'Max Paredes',
    'Periférica',
    'San Antonio',
    'Sur',
    'Mallasa',
  ];
}
