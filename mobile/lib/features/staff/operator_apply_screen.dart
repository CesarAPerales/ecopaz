import 'package:flutter/material.dart';

import '../../core/constants/la_paz.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/services/api_client.dart';
import '../../data/services/ecopaz_api.dart';

/// Postulación para ser operador (trabajador). Se envía sin iniciar sesión:
/// crea la cuenta como vecino con una solicitud pendiente que el admin revisa.
class OperatorApplyScreen extends StatefulWidget {
  const OperatorApplyScreen({super.key});

  @override
  State<OperatorApplyScreen> createState() => _OperatorApplyScreenState();
}

class _OperatorApplyScreenState extends State<OperatorApplyScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _experience = TextEditingController();

  final Set<String> _zones = <String>{};
  String? _zonesError;
  bool _obscure = true;
  bool _sending = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _experience.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (_zones.isEmpty) {
      setState(() => _zonesError = 'Selecciona al menos una zona.');
      return;
    }
    if (!valid) return;

    setState(() {
      _zonesError = null;
      _sending = true;
    });
    try {
      await EcoPazApi.instance.registerOperator(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        zones: _zones.toList(),
        experience: _experience.text.trim(),
      );
      if (!mounted) return;
      showAppSnack(
        context,
        '¡Solicitud enviada! Entraste como vecino mientras el administrador la revisa.',
      );
      // Al crear la sesión, AuthGate ya muestra la app debajo: cerramos esta pantalla.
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
      title: 'Postúlate como trabajador',
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Text(
                'Completa tus datos y elige las zonas donde quieres trabajar. '
                'El administrador revisará tu solicitud como una entrevista y la aprobará o rechazará.',
                style: AppText.arvo(size: 13, color: AppColors.navInactive, height: 1.35),
              ),
              const SizedBox(height: 16),
              FormSection(
                title: 'Tus datos',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      style: AppText.arvo(size: 15),
                      decoration: AppInputs.decoration('Nombre completo'),
                      validator: (v) =>
                          (v ?? '').trim().length < 2 ? 'Escribe tu nombre.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      style: AppText.arvo(size: 15),
                      decoration: AppInputs.decoration('Correo electrónico'),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
                          return 'Correo inválido.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      style: AppText.arvo(size: 15),
                      decoration: AppInputs.decoration('Contraseña').copyWith(
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Mostrar' : 'Ocultar',
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            color: Colors.white70,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) {
                        final value = v ?? '';
                        if (value.length < 8) return 'Mínimo 8 caracteres.';
                        if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
                            !RegExp(r'[0-9]').hasMatch(value)) {
                          return 'Debe tener letras y números.';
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
                    'Cuéntale al municipio tu experiencia (años, trabajos previos...)',
                  ),
                ),
              ),
              FormSection(
                title: 'Zonas donde quieres trabajar',
                errorText: _zonesError,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final zone in LaPaz.zones)
                      AppChoiceChip(
                        label: zone,
                        selected: _zones.contains(zone),
                        onSelected: (on) => setState(() {
                          if (on) {
                            _zones.add(zone);
                          } else {
                            _zones.remove(zone);
                          }
                          _zonesError = null;
                        }),
                      ),
                  ],
                ),
              ),
              PrimaryButton(
                label: 'Enviar solicitud',
                icon: Icons.badge_rounded,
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
