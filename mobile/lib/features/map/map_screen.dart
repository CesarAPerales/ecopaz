import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/status_style.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/models/container_point.dart';
import '../../data/models/report.dart';
import '../../data/models/zone_stat.dart';
import '../../data/services/ecopaz_api.dart';
import '../../data/services/location_service.dart';
import 'la_paz_map.dart';
import 'map_markers.dart';

enum _MapMode { containers, zones }

/// Mapa (mockup 3): contenedores y análisis de zonas de La Paz.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final EcoPazApi _api = EcoPazApi.instance;
  final MapController _controller = MapController();
  final MapOptions _options = LaPazMap.options();

  _MapMode _mode = _MapMode.containers;
  bool _loading = true;
  String? _error;
  LatLng? _me;

  List<ContainerPoint> _containers = const [];
  List<ZoneStat> _zones = const [];
  List<Report> _reports = const [];

  @override
  void initState() {
    super.initState();
    _findMe();
    _loadContainers();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Punto azul con tu ubicación (solo si estás dentro de La Paz).
  Future<void> _findMe() async {
    try {
      final p = await LocationService.current();
      if (!mounted || !isInsideLaPaz(p.latitude, p.longitude)) return;
      setState(() => _me = LatLng(p.latitude, p.longitude));
    } on LocationException {
      // Sin GPS o sin permiso: el mapa funciona igual.
    }
  }

  Future<void> _loadContainers() async {
    setState(() {
      _mode = _MapMode.containers;
      _loading = true;
      _error = null;
    });
    try {
      final list = await _api.containers();
      if (!mounted) return;
      setState(() {
        _containers = list;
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

  Future<void> _loadZones() async {
    setState(() {
      _mode = _MapMode.zones;
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        _api.zoneAnalysis(),
        _api.reports(),
      ]);
      if (!mounted) return;
      setState(() {
        _zones = results[0] as List<ZoneStat>;
        _reports = results[1] as List<Report>;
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

  Future<void> _onContainersTap() async {
    if (_mode != _MapMode.containers || _error != null) {
      await _loadContainers();
    }
  }

  Future<void> _onZonesTap() async {
    if (_mode != _MapMode.zones || _error != null) {
      await _loadZones();
    }
    if (!mounted || _error != null) return;
    _openZoneSheet();
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'alta':
        return const Color(0xFFE53935);
      case 'media':
        return const Color(0xFFFFA000);
      default:
        return AppColors.progressGreen;
    }
  }

  List<Marker> _buildMarkers() {
    if (_mode == _MapMode.containers) {
      return _containers.map((c) {
        final types =
            c.types.map((t) => WasteCategory.fromKey(t).label).join(', ');
        return pinMarker(
          LatLng(c.lat, c.lng),
          const Color(0xFF2E7D32),
          onTap: () => showMarkerInfo(context, c.name, '${c.address}\n$types'),
        );
      }).toList();
    }
    return _reports
        .where((r) => r.status != 'cerrado' && r.status != 'invalido')
        .map((r) {
      final category = WasteCategory.fromKey(r.category).label;
      return pinMarker(
        LatLng(r.lat, r.lng),
        statusColor(r.status),
        onTap: () => showMarkerInfo(
          context,
          'Basura: $category',
          '${statusLabel(r.status)} · ${r.zone}\n${r.description}',
        ),
      );
    }).toList();
  }

  List<CircleMarker> _buildCircles() {
    return _zones.map((z) {
      final color = _severityColor(z.severity);
      return CircleMarker(
        point: LatLng(z.lat, z.lng),
        radius: 900,
        useRadiusInMeter: true,
        color: color.withAlpha(70),
        borderColor: color,
        borderStrokeWidth: 2,
      );
    }).toList();
  }

  void _openZoneSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF063D24),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 4),
                  child: Text(
                    'Análisis de zonas',
                    style: AppText.arvo(size: 20, weight: FontWeight.w700),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                  child: Text(
                    'Zonas con más basura pendiente de recoger.',
                    style: AppText.arvo(size: 13, color: AppColors.navInactive),
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    itemCount: _zones.length,
                    itemBuilder: (_, i) => _ZoneTile(
                      stat: _zones[i],
                      color: _severityColor(_zones[i].severity),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _controller.move(LatLng(_zones[i].lat, _zones[i].lng), 14.5);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    return Column(
      children: [
        const ScreenHeader(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _controller,
                    options: _options,
                    children: [
                      LaPazMap.tileLayer(),
                      if (_mode == _MapMode.zones)
                        CircleLayer(circles: _buildCircles()),
                      MarkerLayer(markers: _buildMarkers()),
                      if (me != null) MarkerLayer(markers: [myLocationMarker(me)]),
                      LaPazMap.attribution(),
                    ],
                  ),
                  if (_loading)
                    const Positioned.fill(
                      child: ColoredBox(
                        color: Color(0x55000000),
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      ),
                    ),
                  if (_error != null)
                    Positioned(
                      left: 10,
                      right: 10,
                      top: 10,
                      child: _ErrorBanner(
                        message: _error!,
                        onRetry:
                            _mode == _MapMode.zones ? _loadZones : _loadContainers,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: OutlinedPill(
            radius: 30,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: _ModeButton(
                    label: 'Ubicar contenedores',
                    selected: _mode == _MapMode.containers,
                    onTap: _onContainersTap,
                  ),
                ),
                Expanded(
                  child: _ModeButton(
                    label: 'Analizar zonas',
                    selected: _mode == _MapMode.zones,
                    onTap: _onZonesTap,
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

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.white.withAlpha(36) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppText.arvo(
            size: 14,
            weight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.navInactive,
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF8B1E1E),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(message, style: AppText.arvo(size: 13)),
            ),
            IconButton(
              tooltip: 'Reintentar',
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoneTile extends StatelessWidget {
  const _ZoneTile({
    required this.stat,
    required this.color,
    required this.onTap,
  });

  final ZoneStat stat;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: OutlinedPill(
        radius: 22,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stat.zone,
                    style: AppText.arvo(size: 16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${stat.pending} pendientes · ${stat.inProgress} en proceso · ${stat.resolved} resueltos',
                    style: AppText.arvo(size: 12, color: AppColors.navInactive),
                  ),
                ],
              ),
            ),
            Text(
              'Nivel ${stat.severity}',
              style: AppText.arvo(size: 12, weight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
