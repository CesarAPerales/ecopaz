import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/container_point.dart';
import '../../data/services/ecopaz_api.dart';
import '../../data/services/location_service.dart';
import '../map/la_paz_map.dart';
import '../map/map_markers.dart';

/// "Punto de reciclaje más cercano": busca desde tu ubicación (o desde el
/// centro de La Paz si estás fuera de la ciudad).
class NearestPointScreen extends StatefulWidget {
  const NearestPointScreen({super.key});

  @override
  State<NearestPointScreen> createState() => _NearestPointScreenState();
}

class _NearestPointScreenState extends State<NearestPointScreen> {
  bool _loading = true;
  String? _error;
  LatLng? _origin;
  bool _usedFallback = false;
  String? _reason;
  MapOptions? _options;
  ContainerPoint? _nearest;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final origin = await LocationService.currentOrCenter();
      final nearest = await EcoPazApi.instance.nearestContainer(
        origin.lat,
        origin.lng,
      );
      if (!mounted) return;
      MapOptions? options;
      if (nearest != null) {
        final meters = nearest.distanceMeters ??
            distanceMeters(origin.lat, origin.lng, nearest.lat, nearest.lng);
        options = LaPazMap.options(
          initialCenter: LatLng(
            (origin.lat + nearest.lat) / 2,
            (origin.lng + nearest.lng) / 2,
          ),
          initialZoomLevel: _zoomFor(meters),
        );
      }
      setState(() {
        _origin = LatLng(origin.lat, origin.lng);
        _usedFallback = origin.fallback;
        _reason = origin.reason;
        _nearest = nearest;
        _options = options;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  double _zoomFor(double meters) {
    if (meters < 500) return 16;
    if (meters < 1500) return 15;
    if (meters < 3000) return 14;
    return 13;
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Punto más cercano',
      child: _body(),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView(message: 'Buscando tu ubicación...');
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);

    final nearest = _nearest;
    final origin = _origin;
    if (nearest == null || origin == null) {
      return const EmptyView(
        message: 'No hay puntos de reciclaje registrados todavía.',
        icon: Icons.eco_rounded,
      );
    }

    final target = LatLng(nearest.lat, nearest.lng);
    final meters = nearest.distanceMeters ??
        distanceMeters(origin.latitude, origin.longitude, nearest.lat, nearest.lng);
    final types =
        nearest.types.map((t) => WasteCategory.fromKey(t).label).join(' · ');

    return Column(
      children: [
        if (_usedFallback)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Column(
              children: [
                Text(
                  '${_reason ?? 'No pudimos ubicarte.'} Buscamos desde el centro de La Paz.',
                  textAlign: TextAlign.center,
                  style: AppText.arvo(size: 13, color: AppColors.warning),
                ),
                TextButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(
                    'Reintentar ubicación',
                    style: AppText.arvo(size: 13, color: AppColors.accent),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: FlutterMap(
                options: _options ?? LaPazMap.options(),
                children: [
                  LaPazMap.tileLayer(),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [origin, target],
                        color: AppColors.accent,
                        strokeWidth: 4,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      myLocationMarker(origin),
                      pinMarker(
                        target,
                        const Color(0xFF2E7D32),
                        onTap: () => showMarkerInfo(
                          context,
                          nearest.name,
                          nearest.address,
                        ),
                      ),
                    ],
                  ),
                  LaPazMap.attribution(),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: OutlinedPill(
            radius: 28,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(Icons.eco_rounded, size: 40, color: AppColors.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nearest.name,
                        style: AppText.arvo(size: 17, weight: FontWeight.w700),
                      ),
                      if (nearest.address.isNotEmpty)
                        Text(
                          nearest.address,
                          style: AppText.arvo(
                            size: 13,
                            color: AppColors.navInactive,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(types, style: AppText.arvo(size: 13)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatDistance(meters),
                  style: AppText.arvo(
                    size: 18,
                    weight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
