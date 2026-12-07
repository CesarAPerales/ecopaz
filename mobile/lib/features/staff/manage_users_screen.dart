import 'package:flutter/material.dart';

import '../../core/constants/la_paz.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/auth_user.dart';
import '../../data/services/auth_session.dart';
import '../../data/services/ecopaz_api.dart';

/// Solo administradores: cambian el rol y activan o desactivan cuentas.
class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  List<AuthUser>? _users;
  String? _error;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await EcoPazApi.instance.adminUsers();
      if (!mounted) return;
      setState(() {
        _users = list;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _update(AuthUser user, {String? role, bool? active, List<String>? zones}) async {
    if (_busyId != null) return;
    setState(() => _busyId = user.id);
    try {
      await EcoPazApi.instance.updateUser(user.id, role: role, active: active, zones: zones);
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  /// Elige las zonas que atiende un operador.
  Future<void> _editZones(AuthUser user) async {
    final selected = <String>{...user.zones};
    final result = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF063D24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.outline, width: 2.5),
          ),
          title: Text('Zonas de ${user.name}', style: AppText.arvo(size: 17, weight: FontWeight.w700)),
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final zone in LaPaz.zones)
                AppChoiceChip(
                  label: zone,
                  selected: selected.contains(zone),
                  onSelected: (on) => setLocal(() {
                    if (on) {
                      selected.add(zone);
                    } else {
                      selected.remove(zone);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('Cancelar', style: AppText.arvo(size: 14)),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(selected.toList()),
              child: Text(
                'Guardar',
                style: AppText.arvo(size: 14, weight: FontWeight.w700, color: AppColors.accent),
              ),
            ),
          ],
        ),
      ),
    );
    if (result != null) await _update(user, zones: result);
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Administrar usuarios', child: _body());
  }

  Widget _body() {
    final users = _users;
    if (users == null) {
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

    final myId = AuthSession.user.value?.id;
    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: users.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final u = users[i];
          final isMe = u.id == myId;
          final busy = _busyId == u.id;
          return OutlinedPill(
            radius: 26,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isMe ? '${u.name} (tú)' : u.name,
                        style: AppText.arvo(size: 16, weight: FontWeight.w700),
                      ),
                    ),
                    if (!u.active)
                      Text(
                        'Desactivada',
                        style: AppText.arvo(size: 12, color: AppColors.error),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${u.email} · ${u.reports} reportes${u.invalidReports > 0 ? ' · ${u.invalidReports} inválidos' : ''}',
                  style: AppText.arvo(size: 12, color: AppColors.navInactive),
                ),
                const SizedBox(height: 12),
                if (busy)
                  const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                    ),
                  )
                else if (isMe)
                  Text(
                    'No puedes cambiar tu propio rol.',
                    style: AppText.arvo(size: 12, color: AppColors.navInactive),
                  )
                else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final role in AuthUser.allRoles)
                        AppChoiceChip(
                          label: AuthUser.roleName(role),
                          selected: u.role == role,
                          onSelected: (_) {
                            if (u.role != role) _update(u, role: role);
                          },
                        ),
                    ],
                  ),
                  if (u.role == 'operador')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              u.zones.isEmpty ? 'Sin zonas asignadas' : 'Zonas: ${u.zones.join(', ')}',
                              style: AppText.arvo(size: 12, color: AppColors.navInactive),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _editZones(u),
                            child: Text(
                              'Editar zonas',
                              style: AppText.arvo(size: 12, color: AppColors.accent),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Cuenta activa',
                          style: AppText.arvo(size: 14),
                        ),
                      ),
                      Switch(
                        value: u.active,
                        activeThumbColor: AppColors.progressGreen,
                        onChanged: (value) => _update(u, active: value),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
