import 'package:flutter/material.dart';

import '../../core/constants/la_paz.dart';
import '../../core/constants/waste_categories.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_client.dart';
import '../../data/services/ecopaz_api.dart';

/// Postulación de reciclador (puede enviarse sin iniciar sesión).
class RecyclerScreen extends StatefulWidget {
  const RecyclerScreen({super.key});

  @override
  State<RecyclerScreen> createState() => _RecyclerScreenState();
}

class _RecyclerScreenState extends State<RecyclerScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _ci = TextEditingController();
  final TextEditingController _experience = TextEditingController();

  final Set<String> _materials = <String>{};
  String _zone = LaPaz.zones.first;
  String? _materialsError;
  bool _sending = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _ci.dispose();
    _experience.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (_materials.isEmpty) {
      setState(() => _materialsError = 'Selecciona al menos un material.');
      return;
    }
    if (!valid) return;

    setState(() {
      _materialsError = null;
      _sending = true;
    });
    try {
      await EcoPazApi.instance.createRecycler(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        ci: _ci.text.trim(),
        materials: _materials.toList(),
        zone: _zone,
        experience: _experience.text.trim(),
      );
      if (!mounted) return;
      showAppSnack(context, '¡Postulación enviada! El equipo la revisará antes de publicarte.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message, error: true);
    } on Object {
      if (!mounted) return;
      showAppSnack(context, 'No se pudo enviar la postulación. Intenta de nuevo.', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Postúlate como reciclador',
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
                title: 'Datos del reciclador',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      style: AppText.arvo(size: 15),
                      decoration: AppInputs.decoration('Nombre o asociación'),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (value.length < 2) return 'Escribe un nombre válido.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      style: AppText.arvo(size: 15),
                      decoration: AppInputs.decoration('Teléfono / WhatsApp'),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (!RegExp(r'^[0-9+\s-]{7,15}$').hasMatch(value)) {
                          return 'Ingresa un teléfono válido (7 a 15 dígitos).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _ci,
                      keyboardType: TextInputType.text,
                      style: AppText.arvo(size: 15),
                      decoration: AppInputs.decoration('Carnet de identidad (CI)'),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (!RegExp(r'^[0-9A-Za-z-]{5,20}$').hasMatch(value)) {
                          return 'Ingresa un carnet válido (5 a 20 caracteres).';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              FormSection(
                title: 'Experiencia (opcional)',
                child: TextFormField(
                  controller: _experience,
                  maxLength: 300,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppText.arvo(size: 15),
                  decoration: AppInputs.decoration(
                    'Cuéntale al municipio tu experiencia (años, asociación, zonas...)',
                  ),
                ),
              ),
              FormSection(
                title: 'Materiales que recicla',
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
                title: 'Zona de trabajo',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final zone in LaPaz.zones)
                      AppChoiceChip(
                        label: zone,
                        selected: _zone == zone,
                        onSelected: (_) => setState(() => _zone = zone),
                      ),
                  ],
                ),
              ),
              PrimaryButton(
                label: 'Enviar postulación',
                icon: Icons.person_add_alt_1_rounded,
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
