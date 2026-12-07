import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/la_paz.dart';

/// Configuración del mapa (OpenStreetMap) restringido a la ciudad de La Paz.
/// No necesita API key ni facturación.
class LaPazMap {
  LaPazMap._();

  static const LatLng center = LatLng(LaPaz.centerLat, LaPaz.centerLng);

  static final LatLngBounds bounds = LatLngBounds(
    const LatLng(LaPaz.south, LaPaz.west),
    const LatLng(LaPaz.north, LaPaz.east),
  );

  static const double minZoom = 12;
  static const double maxZoom = 18.5;
  static const double initialZoom = 13.2;

  static const String tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgentPackage = 'bo.chuquiago.chuquiago_recicla';

  /// Opciones del mapa.
  ///
  /// IMPORTANTE: crea las opciones UNA sola vez (en `initState`) y reutilízalas.
  /// Se usa `containCenter` (el centro de la cámara no sale de La Paz) porque
  /// `contain` falla en pantallas anchas (Chrome) donde la ventana es más
  /// grande que la ciudad.
  static MapOptions options({
    LatLng? initialCenter,
    double? initialZoomLevel,
    void Function(TapPosition, LatLng)? onTap,
  }) {
    return MapOptions(
      initialCenter: initialCenter ?? center,
      initialZoom: initialZoomLevel ?? initialZoom,
      minZoom: minZoom,
      maxZoom: maxZoom,
      cameraConstraint: CameraConstraint.containCenter(bounds: bounds),
      interactionOptions: const InteractionOptions(
        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
      ),
      onTap: onTap,
    );
  }

  /// Mapa pequeño de solo lectura (para el detalle de un reporte).
  static MapOptions miniOptions(LatLng at) {
    return MapOptions(
      initialCenter: at,
      initialZoom: 16.5,
      interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
    );
  }

  static Widget tileLayer() {
    return TileLayer(
      urlTemplate: tileUrl,
      userAgentPackageName: userAgentPackage,
    );
  }

  /// Atribución obligatoria de OpenStreetMap.
  static Widget attribution() {
    return const RichAttributionWidget(
      attributions: [
        TextSourceAttribution('© OpenStreetMap contributors'),
      ],
    );
  }
}
