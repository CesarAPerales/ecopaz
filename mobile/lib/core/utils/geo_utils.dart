import 'dart:math' as math;

import '../constants/la_paz.dart';

/// ¿Las coordenadas están dentro de la ciudad de La Paz?
bool isInsideLaPaz(double lat, double lng) {
  return lat >= LaPaz.south &&
      lat <= LaPaz.north &&
      lng >= LaPaz.west &&
      lng <= LaPaz.east;
}

/// Distancia en metros entre dos puntos (fórmula de Haversine).
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const earthRadius = 6371000.0;
  double toRad(double deg) => deg * math.pi / 180;

  final dLat = toRad(lat2 - lat1);
  final dLng = toRad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(toRad(lat1)) *
          math.cos(toRad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * earthRadius * math.asin(math.sqrt(a));
}

/// "850 m" o "1.4 km".
String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}
