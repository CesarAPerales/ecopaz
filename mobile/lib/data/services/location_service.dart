import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';

import '../../core/constants/la_paz.dart';
import '../../core/utils/geo_utils.dart';

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Acceso al GPS con manejo de permisos.
class LocationService {
  LocationService._();

  /// Devuelve `true` si ya hay (o se concedió) permiso de ubicación.
  /// Nunca lanza excepciones.
  static Future<bool> ensurePermission() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  /// Ubicación actual. Lanza [LocationException] con un mensaje claro.
  static Future<Position> current() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        throw const LocationException('Activa el GPS de tu teléfono.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const LocationException(
          'Necesitamos permiso de ubicación. Acéptalo en la ventana del navegador o del teléfono.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationException(
          'El permiso de ubicación está bloqueado. Actívalo en los ajustes.',
        );
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          // En el navegador la alta precisión puede tardar mucho.
          accuracy: kIsWeb ? LocationAccuracy.medium : LocationAccuracy.high,
          timeLimit: Duration(seconds: 25),
        ),
      );
    } on LocationException {
      rethrow;
    } on TimeoutException {
      throw const LocationException(
        'Tardó demasiado en obtener tu ubicación. Inténtalo de nuevo.',
      );
    } catch (_) {
      throw const LocationException('No se pudo obtener tu ubicación.');
    }
  }

  /// Igual que [current], pero si no se puede ubicar o el usuario está fuera
  /// de La Paz devuelve el centro de la ciudad y explica el motivo.
  static Future<({double lat, double lng, bool fallback, String? reason})>
      currentOrCenter() async {
    String? reason;
    try {
      final p = await current();
      if (isInsideLaPaz(p.latitude, p.longitude)) {
        return (
          lat: p.latitude,
          lng: p.longitude,
          fallback: false,
          reason: null,
        );
      }
      reason =
          'Tu ubicación (${p.latitude.toStringAsFixed(3)}, ${p.longitude.toStringAsFixed(3)}) está fuera de La Paz.';
    } on LocationException catch (e) {
      reason = e.message;
    }
    return (
      lat: LaPaz.centerLat,
      lng: LaPaz.centerLng,
      fallback: true,
      reason: reason,
    );
  }
}
