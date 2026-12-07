import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Marcador en forma de pin que apunta al lugar exacto.
Marker pinMarker(
  LatLng point,
  Color color, {
  VoidCallback? onTap,
  IconData icon = Icons.location_on,
}) {
  return Marker(
    point: point,
    width: 44,
    height: 44,
    alignment: Alignment.topCenter,
    child: GestureDetector(
      onTap: onTap,
      child: Icon(
        icon,
        color: color,
        size: 44,
        shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
      ),
    ),
  );
}

/// Punto azul de "tu ubicación".
Marker myLocationMarker(LatLng point) {
  return Marker(
    point: point,
    width: 24,
    height: 24,
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E88E5),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4)],
      ),
    ),
  );
}

/// Muestra los datos de un marcador en una hoja inferior.
void showMarkerInfo(BuildContext context, String title, String subtitle) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF063D24),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.arvo(size: 18, weight: FontWeight.w700)),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: AppText.arvo(size: 14, color: AppColors.navInactive),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
