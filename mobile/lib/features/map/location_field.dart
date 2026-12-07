import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../data/services/location_service.dart';
import 'location_picker_screen.dart';

/// Campo de formulario para elegir una ubicación dentro de La Paz,
/// ya sea con el GPS o tocando el mapa de Google.
class LocationField extends StatefulWidget {
  const LocationField({
    super.key,
    required this.location,
    required this.onChanged,
  });

  final LatLng? location;
  final ValueChanged<LatLng> onChanged;

  @override
  State<LocationField> createState() => _LocationFieldState();
}

class _LocationFieldState extends State<LocationField> {
  bool _locating = false;

  Future<void> _openPicker() async {
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute<LatLng>(
        builder: (_) => LocationPickerScreen(initial: widget.location),
      ),
    );
    if (result != null) widget.onChanged(result);
  }

  Future<void> _useGps() async {
    setState(() => _locating = true);
    try {
      final position = await LocationService.current();
      if (!mounted) return;
      if (!isInsideLaPaz(position.latitude, position.longitude)) {
        showAppSnack(
          context,
          'Estás fuera de La Paz. Elige el punto en el mapa.',
          error: true,
        );
        return;
      }
      widget.onChanged(LatLng(position.latitude, position.longitude));
    } on LocationException catch (e) {
      if (mounted) showAppSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedPill(
          radius: 24,
          onTap: _openPicker,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Icon(
                location == null
                    ? Icons.add_location_alt_outlined
                    : Icons.location_on_rounded,
                color: location == null ? Colors.white70 : AppColors.accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  location == null
                      ? 'Toca para elegir en el mapa'
                      : '${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}',
                  style: AppText.arvo(
                    size: 15,
                    color: location == null ? Colors.white70 : Colors.white,
                  ),
                ),
              ),
              const Icon(Icons.map_outlined, color: Colors.white70),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: _locating ? 'Buscando ubicación...' : 'Usar mi ubicación',
          icon: Icons.my_location_rounded,
          onPressed: _locating ? null : _useGps,
        ),
      ],
    );
  }
}
