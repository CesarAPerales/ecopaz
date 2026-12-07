import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/services/location_service.dart';
import 'la_paz_map.dart';
import 'map_markers.dart';

/// Pantalla para elegir un punto en el mapa. Solo permite puntos dentro de
/// La Paz. Devuelve un [LatLng] con `Navigator.pop`, o `null` si se cancela.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.initial});

  final LatLng? initial;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final MapController _controller = MapController();
  late final MapOptions _options;
  LatLng? _picked;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null && isInsideLaPaz(initial.latitude, initial.longitude)) {
      _picked = initial;
    }
    // Las opciones se crean UNA sola vez: recrearlas en cada build rompe la
    // restricción de cámara de flutter_map.
    _options = LaPazMap.options(
      initialCenter: _picked,
      initialZoomLevel: _picked == null ? null : 16,
      onTap: (tapPosition, point) => _pick(point),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pick(LatLng point) {
    if (!isInsideLaPaz(point.latitude, point.longitude)) {
      showAppSnack(
        context,
        'Solo puedes elegir ubicaciones dentro de la ciudad de La Paz.',
        error: true,
      );
      return;
    }
    setState(() => _picked = point);
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final position = await LocationService.current();
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      if (!isInsideLaPaz(point.latitude, point.longitude)) {
        showAppSnack(
          context,
          'Tu ubicación actual está fuera de La Paz. Elige un punto en el mapa.',
          error: true,
        );
      } else {
        _pick(point);
        _controller.move(point, 16.5);
      }
    } on LocationException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final picked = _picked;

    return SubPageScaffold(
      title: 'Elegir ubicación',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Text(
              'Toca el mapa para marcar el lugar. Solo se permiten puntos en La Paz.',
              style: AppText.arvo(size: 13, color: AppColors.navInactive),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: FlutterMap(
                  mapController: _controller,
                  options: _options,
                  children: [
                    LaPazMap.tileLayer(),
                    if (picked != null)
                      MarkerLayer(
                        markers: [pinMarker(picked, const Color(0xFFE53935))],
                      ),
                    LaPazMap.attribution(),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        picked == null
                            ? 'Aún no elegiste un punto.'
                            : '${picked.latitude.toStringAsFixed(5)}, ${picked.longitude.toStringAsFixed(5)}',
                        style: AppText.arvo(size: 14),
                      ),
                    ),
                    SecondaryButton(
                      label: _locating ? 'Buscando...' : 'Mi ubicación',
                      icon: Icons.my_location_rounded,
                      onPressed: _locating ? null : _useMyLocation,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Confirmar ubicación',
                  icon: Icons.check_rounded,
                  onPressed: picked == null
                      ? null
                      : () => Navigator.of(context).pop(picked),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
