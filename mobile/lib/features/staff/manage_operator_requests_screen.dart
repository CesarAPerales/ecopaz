import 'package:flutter/material.dart';

import '../../core/constants/la_paz.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/auth_user.dart';
import '../../data/services/ecopaz_api.dart';
import 'manage_recyclers_screen.dart' show PrimaryChipButton;

/// Solo administradores: revisan las solicitudes de vecinos que quieren ser
/// operadores. Al aprobar, el admin confirma (o ajusta) las zonas pedidas.
class ManageOperatorRequestsScreen extends StatefulWidget {
  const ManageOperatorRequestsScreen({super.key});

  @override
  State<ManageOperatorRequestsScreen> createState() => _ManageOperatorRequestsScreenState();
}

class _ManageOperatorRequestsScreenState extends State<ManageOperatorRequestsScreen> {
  List<AuthUser>? _items;
  String? _error;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await EcoPazApi.instance.operatorRequests();
      if (!mounted) return;
      setState(() {
        _items = list;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_items == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _approve(AuthUser u) async {
    final zones = await _confirmZones(u);
    if (zones == null) return;
    if (zones.isEmpty) {
      showAppSnack(context, 'Asigna al menos una zona para aprobar.', error: true);
      return;
    }
    await _decide(u, approve: true, zones: zones);
  }

  Future<void> _decide(AuthUser u, {required bool approve, List<String>? zones}) async {
    if (_busyId != null) return;
    setState(() => _busyId = u.id);
    try {
      await EcoPazApi.instance.decideOperatorRequest(u.id, approve: approve, zones: zones);
      if (mounted) {
        showAppSnack(
          context,
          approve ? '${u.name} ahora es operador.' : 'Solicitud de ${u.name} rechazada.',
        );
      }
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  /// Diálogo para confirmar o ajustar las zonas que pidió el postulante.
  Future<List<String>?> _confirmZones(AuthUser u) {
    final selected = <String>{...u.requestedZones};
    return showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF063D24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.outline, width: 2.5),
          ),
          title: Text('Zonas de ${u.name}', style: AppText.arvo(size: 17, weight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Confirma o ajusta las zonas donde trabajará.',
                style: AppText.arvo(size: 12, color: AppColors.navInactive),
              ),
              const SizedBox(height: 12),
              Wrap(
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
                'Aprobar',
                style: AppText.arvo(size: 14, weight: FontWeight.w700, color: AppColors.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Solicitudes de trabajo', child: _body());
  }

  Widget _body() {
    final items = _items;
    if (items == null) {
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
    if (items.isEmpty) {
      return const EmptyView(
        message: 'No hay solicitudes de trabajo pendientes.',
        icon: Icons.badge_outlined,
      );
    }

    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final u = items[i];
          final busy = _busyId == u.id;
          final zones = u.requestedZones.isEmpty ? '—' : u.requestedZones.join(', ');
          return OutlinedPill(
            radius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.name, style: AppText.arvo(size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(u.email, style: AppText.arvo(size: 12, color: AppColors.navInactive)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.place_rounded, size: 15, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Zonas que pide: $zones',
                        style: AppText.arvo(size: 12, color: AppColors.navInactive),
                      ),
                    ),
                  ],
                ),
                if (u.experience.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Experiencia: ${u.experience}',
                      style: AppText.arvo(size: 12, color: Colors.white70),
                    ),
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
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      PrimaryChipButton(
                        label: 'Aprobar',
                        icon: Icons.check_rounded,
                        onTap: () => _approve(u),
                      ),
                      SecondaryButton(
                        label: 'Rechazar',
                        icon: Icons.close_rounded,
                        onPressed: () => _decide(u, approve: false),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
