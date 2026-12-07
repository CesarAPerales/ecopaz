import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/auth_user.dart';
import '../../data/models/profile.dart';
import '../../data/services/api_client.dart';
import '../../data/services/ecopaz_api.dart';
import '../operator/operator_stats_screen.dart';
import '../pickup/my_pickups_screen.dart';
import '../reports/my_reports_screen.dart';

/// Perfil (mockup 6).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.active});

  final bool active;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Profile? _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) _load();
  }

  Future<void> _load() async {
    try {
      final profile = await EcoPazApi.instance.profile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_profile == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _edit(Profile profile) async {
    final updated = await showModalBottomSheet<Profile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF063D24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _EditProfileSheet(profile: profile),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
      showAppSnack(context, 'Perfil actualizado.');
    }
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF063D24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.outline, width: 2.5),
        ),
        title: Text('¿Cerrar sesión?', style: AppText.arvo(size: 18, weight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancelar', style: AppText.arvo(size: 14)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Cerrar sesión',
              style: AppText.arvo(size: 14, weight: FontWeight.w700, color: AppColors.accent),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await EcoPazApi.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ScreenHeader(),
        Expanded(child: _content()),
      ],
    );
  }

  Widget _content() {
    final profile = _profile;
    if (profile == null) {
      if (_error != null) {
        return ErrorView(
          message: _error!,
          onRetry: () {
            setState(() => _error = null);
            _load();
          },
        );
      }
      return const LoadingView();
    }

    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        children: [
          Center(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withAlpha(40),
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Icon(Icons.person_rounded, size: 72, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            profile.name,
            textAlign: TextAlign.center,
            style: AppText.arvo(size: 24, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Zona ${profile.zone}',
            textAlign: TextAlign.center,
            style: AppText.arvo(size: 14, color: AppColors.navInactive),
          ),
          const SizedBox(height: 10),
          Center(child: _RoleBadge(role: profile.role)),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(child: _StatTile(value: profile.reports, label: 'Reportes')),
              const SizedBox(width: 10),
              Expanded(child: _StatTile(value: profile.pickups, label: 'Recolecciones')),
              const SizedBox(width: 10),
              Expanded(child: _StatTile(value: profile.recyclers, label: 'Recicladores')),
            ],
          ),
          const SizedBox(height: 22),
          _InfoRow(icon: Icons.email_rounded, text: profile.email),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.phone_rounded,
            text: profile.phone.isEmpty ? 'Sin teléfono' : profile.phone,
          ),
          const SizedBox(height: 26),
          PrimaryButton(
            label: 'Editar perfil',
            icon: Icons.edit_rounded,
            onPressed: () => _edit(profile),
          ),
          if (profile.role == 'vecino') ...[
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Mis reportes',
              icon: Icons.fact_check_outlined,
              onPressed: () => _open(const MyReportsScreen()),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Mis solicitudes de recolección',
              icon: Icons.local_shipping_outlined,
              onPressed: () => _open(const MyPickupsScreen()),
            ),
          ],
          if (profile.role == 'operador') ...[
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Mi desempeño y calificaciones',
              icon: Icons.insights_rounded,
              onPressed: () => _open(const OperatorStatsScreen()),
            ),
          ],
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Cerrar sesión',
            icon: Icons.logout_rounded,
            onPressed: _confirmLogout,
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    final color = role == 'admin'
        ? const Color(0xFFFFC857)
        : role == 'operador'
            ? AppColors.accent
            : Colors.white70;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        AuthUser.roleName(role),
        style: AppText.arvo(size: 12, weight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return OutlinedPill(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      child: Column(
        children: [
          Text('$value', style: AppText.arvo(size: 24, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.arvo(size: 11, color: AppColors.navInactive),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return OutlinedPill(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: AppText.arvo(size: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.profile});

  final Profile profile;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile.name);
    _email = TextEditingController(text: widget.profile.email);
    _phone = TextEditingController(text: widget.profile.phone);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final updated = await EcoPazApi.instance.updateProfile(
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, e.message, error: true);
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, 'No se pudo guardar. Intenta de nuevo.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Editar perfil',
                  style: AppText.arvo(size: 20, weight: FontWeight.w700),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  style: AppText.arvo(size: 15),
                  decoration: AppInputs.decoration('Nombre'),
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
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  style: AppText.arvo(size: 15),
                  decoration: AppInputs.decoration('Teléfono (opcional)'),
                  validator: (v) {
                    final value = (v ?? '').trim();
                    if (value.isNotEmpty &&
                        !RegExp(r'^[0-9+\s-]{7,15}$').hasMatch(value)) {
                      return 'Teléfono inválido.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                PrimaryButton(
                  label: 'Guardar cambios',
                  icon: Icons.save_rounded,
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
