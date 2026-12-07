import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/services/api_client.dart';
import '../../data/services/ecopaz_api.dart';
import '../map/location_field.dart';

/// "Solicita recolección": el camión pasa por tu dirección.
class PickupScreen extends StatefulWidget {
  const PickupScreen({super.key});

  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _notes = TextEditingController();

  final Set<String> _materials = <String>{};
  LatLng? _location;
  String? _locationError;
  String? _materialsError;
  bool _sending = false;

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    final location = _location;

    setState(() {
      _locationError = location == null ? 'Elige tu ubicación en el mapa.' : null;
      _materialsError =
          _materials.isEmpty ? 'Selecciona al menos un material.' : null;
    });
    if (!valid || location == null || _materials.isEmpty) return;

    if (!isInsideLaPaz(location.latitude, location.longitude)) {
      setState(() => _locationError = 'La ubicación debe estar en La Paz.');
      return;
    }

    setState(() => _sending = true);
    try {
      await EcoPazApi.instance.createPickup(
        address: _address.text.trim(),
        lat: location.latitude,
        lng: location.longitude,
        materials: _materials.toList(),
        notes: _notes.text.trim(),
      );
      if (!mounted) return;
      showAppSnack(context, '¡Recolección solicitada! Te avisaremos pronto.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message, error: true);
    } on Object {
      if (!mounted) return;
      showAppSnack(context, 'No se pudo enviar la solicitud. Intenta de nuevo.', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Solicita recolección',
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              FormSection(
                title: 'Dirección',
                child: TextFormField(
                  controller: _address,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppText.arvo(size: 15),
                  decoration: AppInputs.decoration(
                    'Calle, número o referencia',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().length < 3) {
                      return 'Escribe tu dirección.';
                    }
                    return null;
                  },
                ),
              ),
              FormSection(
                title: 'Ubicación en La Paz',
                errorText: _locationError,
                child: LocationField(
                  location: _location,
                  onChanged: (point) => setState(() {
                    _location = point;
                    _locationError = null;
                  }),
                ),
              ),
              FormSection(
                title: 'Materiales a recolectar',
                errorText: _materialsError,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in WasteCategory.recyclable)
                      AppChoiceChip(
                        label: c.label,
                        icon: c.icon,
                        selected: _materials.contains(c.key),
                        onSelected: (on) => setState(() {
                          if (on) {
                            _materials.add(c.key);
                          } else {
                            _materials.remove(c.key);
                          }
                          _materialsError = null;
                        }),
                      ),
                  ],
                ),
              ),
              FormSection(
                title: 'Notas (opcional)',
                child: TextFormField(
                  controller: _notes,
                  maxLength: 300,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppText.arvo(size: 15),
                  decoration: AppInputs.decoration(
                    'Indicaciones para el camión',
                    hint: 'Ej: bolsas en la puerta verde',
                  ),
                ),
              ),
              PrimaryButton(
                label: 'Solicitar recolección',
                icon: Icons.local_shipping_rounded,
                loading: _sending,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
