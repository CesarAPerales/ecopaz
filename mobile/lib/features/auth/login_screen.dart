import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/gradient_background.dart';
import '../../data/services/api_client.dart';
import '../../data/services/ecopaz_api.dart';
import '../recyclers/recycler_screen.dart';
import '../staff/operator_apply_screen.dart';

/// Inicio de sesión y registro de vecinos.
/// Operadores y administradores los crea un administrador.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  bool _registering = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    try {
      final api = EcoPazApi.instance;
      if (_registering) {
        await api.register(_name.text.trim(), _email.text.trim(), _password.text);
      } else {
        await api.login(_email.text.trim(), _password.text);
      }
      // Al iniciar sesión, AuthGate reemplaza esta pantalla automáticamente.
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message, error: true);
    } on Object {
      if (!mounted) return;
      showAppSnack(context, 'No se pudo conectar. Intenta de nuevo.', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(String email, String password) {
    setState(() {
      _registering = false;
      _email.text = email;
      _password.text = password;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blueDeep,
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    children: [
                      Image.asset(
                        AppAssets.logo,
                        width: 104,
                        filterQuality: FilterQuality.high,
                      ),
                      const SizedBox(height: 14),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Eco',
                              style: AppText.arvo(size: 44, weight: FontWeight.w700),
                            ),
                            TextSpan(
                              text: 'Paz',
                              style: AppText.arvo(
                                size: 44,
                                weight: FontWeight.w700,
                                color: AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Gestión de residuos en La Paz',
                        style: AppText.arvo(size: 14, color: AppColors.navInactive),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _TabButton(
                              label: 'Ingresar',
                              selected: !_registering,
                              onTap: () => setState(() => _registering = false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _TabButton(
                              label: 'Crear cuenta',
                              selected: _registering,
                              onTap: () => setState(() => _registering = true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (_registering) ...[
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          style: AppText.arvo(size: 15),
                          decoration: AppInputs.decoration('Nombre completo'),
                          validator: (v) => (v ?? '').trim().length < 2
                              ? 'Escribe tu nombre.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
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
                        onFieldSubmitted: (_) => _submit(),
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
                          if (value.isEmpty) return 'Escribe tu contraseña.';
                          if (_registering) {
                            if (value.length < 8) return 'Mínimo 8 caracteres.';
                            if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
                                !RegExp(r'[0-9]').hasMatch(value)) {
                              return 'Debe tener letras y números.';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),
                      PrimaryButton(
                        label: _registering ? 'Crear cuenta' : 'Ingresar',
                        icon: _registering
                            ? Icons.person_add_alt_1_rounded
                            : Icons.login_rounded,
                        loading: _loading,
                        onPressed: _submit,
                      ),
                      if (_registering)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'Las cuentas nuevas son de tipo Vecino.',
                            textAlign: TextAlign.center,
                            style: AppText.arvo(size: 12, color: AppColors.navInactive),
                          ),
                        ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const RecyclerScreen()),
                        ),
                        icon: const Icon(Icons.recycling_rounded, color: Colors.white, size: 20),
                        label: Text(
                          '¿Eres reciclador? Postúlate aquí',
                          style: AppText.arvo(size: 13, weight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const OperatorApplyScreen()),
                        ),
                        icon: const Icon(Icons.badge_rounded, color: Colors.white, size: 20),
                        label: Text(
                          '¿Quieres ser trabajador? Postúlate aquí',
                          style: AppText.arvo(size: 13, weight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      if (kDebugMode) ...[
                        const SizedBox(height: 26),
                        Text(
                          'Acceso de prueba (solo en desarrollo)',
                          style: AppText.arvo(size: 12, color: AppColors.navInactive),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            SecondaryButton(
                              label: 'Vecino',
                              icon: Icons.person_rounded,
                              onPressed: () => _fillDemo('vecino@ecopaz.bo', 'Vecino123!'),
                            ),
                            SecondaryButton(
                              label: 'Operador',
                              icon: Icons.engineering_rounded,
                              onPressed: () => _fillDemo('operador@ecopaz.bo', 'Operador123!'),
                            ),
                            SecondaryButton(
                              label: 'Admin',
                              icon: Icons.admin_panel_settings_rounded,
                              onPressed: () => _fillDemo('admin@ecopaz.bo', 'Admin123!'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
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
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : Colors.white.withAlpha(16),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? Colors.transparent : Colors.white.withAlpha(46),
            width: 1.3,
          ),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.accent.withAlpha(70), blurRadius: 16, offset: const Offset(0, 6))]
              : null,
        ),
        child: Text(
          label,
          style: AppText.arvo(
            size: 15,
            weight: FontWeight.w700,
            color: selected ? AppColors.inkOnAccent : Colors.white,
          ),
        ),
      ),
    );
  }
}
