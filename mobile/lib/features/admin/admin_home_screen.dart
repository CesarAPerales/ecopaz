import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/status_style.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/stars.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/admin_summary.dart';
import '../../data/services/ecopaz_api.dart';
import '../pickup/my_pickups_screen.dart';
import '../staff/manage_operator_requests_screen.dart';
import '../staff/manage_recyclers_screen.dart';
import '../staff/manage_reports_screen.dart';
import '../staff/manage_users_screen.dart';
import 'admin_operators_screen.dart';

/// Inicio del administrador: resumen del servicio y accesos de gestión.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key, required this.active});

  final bool active;

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  AdminSummary? _summary;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AdminHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) _load();
  }

  Future<void> _load() async {
    try {
      final s = await EcoPazApi.instance.adminSummary();
      if (!mounted) return;
      setState(() {
        _summary = s;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_summary == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) _load();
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
    final s = _summary;
    if (s == null) {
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

    final hours = s.avgResolutionHours;
    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Text('Panel de administración', style: AppText.arvo(size: 21, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            'Control general del servicio',
            style: AppText.arvo(size: 12.5, color: AppColors.navInactive),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  icon: Icons.fact_check_rounded,
                  value: '${s.reportsTotal}',
                  label: 'Reportes',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  icon: Icons.warning_amber_rounded,
                  value: '${s.needsAttention}',
                  label: 'Requieren atención',
                  highlight: s.needsAttention > 0,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  icon: Icons.timelapse_rounded,
                  value: hours == null ? '—' : '${hours.toStringAsFixed(1)} h',
                  label: 'Tiempo medio',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedPill(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                StarRating(value: s.rating.average ?? 0, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Satisfacción del servicio',
                        style: AppText.arvo(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: AppColors.navInactive,
                          spacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        s.rating.count == 0
                            ? 'Sin calificaciones todavía'
                            : '${s.rating.average!.toStringAsFixed(1)} de promedio · ${s.rating.count} calificaciones',
                        style: AppText.arvo(size: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Reportes por estado'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in s.reportsByStatus.entries)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor(entry.key).withAlpha(38),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor(entry.key), width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: statusColor(entry.key),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${statusLabel(entry.key)} · ${entry.value}',
                        style: AppText.arvo(size: 12, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (s.autoClosed > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                '${s.autoClosed} reportes se cerraron solos por falta de respuesta del vecino.',
                style: AppText.arvo(size: 11, color: AppColors.navInactive),
              ),
            ),
          const SizedBox(height: 22),
          const _SectionTitle('Gestión'),
          const SizedBox(height: 12),
          _MenuTile(
            icon: Icons.fact_check_rounded,
            title: 'Reportes',
            subtitle: '${s.needsAttention} requieren atención',
            badge: s.needsAttention,
            onTap: () => _open(const ManageReportsScreen()),
          ),
          _MenuTile(
            icon: Icons.local_shipping_rounded,
            title: 'Recolecciones',
            subtitle: '${s.pickupsTotal} solicitudes en total',
            onTap: () => _open(const MyPickupsScreen(title: 'Recolecciones')),
          ),
          _MenuTile(
            icon: Icons.groups_rounded,
            title: 'Operadores y calificaciones',
            subtitle: s.unreviewedLowRatings > 0
                ? '${s.unreviewedLowRatings} calificaciones bajas por revisar'
                : 'Desempeño de cada operador',
            badge: s.unreviewedLowRatings,
            onTap: () => _open(const AdminOperatorsScreen()),
          ),
          _MenuTile(
            icon: Icons.badge_rounded,
            title: 'Solicitudes de trabajo',
            subtitle: s.pendingOperators > 0
                ? '${s.pendingOperators} por revisar'
                : 'Postulaciones para ser operador',
            badge: s.pendingOperators,
            onTap: () => _open(const ManageOperatorRequestsScreen()),
          ),
          _MenuTile(
            icon: Icons.admin_panel_settings_rounded,
            title: 'Usuarios',
            subtitle: '${s.vecinos} vecinos · ${s.operadores} operadores · ${s.admins} admin',
            onTap: () => _open(const ManageUsersScreen()),
          ),
          _MenuTile(
            icon: Icons.person_search_rounded,
            title: 'Recicladores',
            subtitle: s.pendingRecyclers > 0
                ? '${s.pendingRecyclers} por aprobar'
                : 'Sin registros pendientes',
            badge: s.pendingRecyclers,
            onTap: () => _open(const ManageRecyclersScreen()),
          ),
        ],
      ),
    );
  }
}

/// Título de sección con una pequeña barra de acento a la izquierda.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 17,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 9),
        Text(text, style: AppText.arvo(size: 15, weight: FontWeight.w700)),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final Color tone = highlight ? AppColors.warning : AppColors.accent;
    return OutlinedPill(
      radius: 20,
      fill: highlight ? AppColors.warning.withAlpha(26) : null,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      child: Column(
        children: [
          Icon(icon, size: 19, color: tone),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppText.arvo(
              size: 23,
              weight: FontWeight.w700,
              color: highlight ? AppColors.warning : Colors.white,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.arvo(size: 10.5, color: AppColors.navInactive, height: 1.15),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedPill(
        radius: 24,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.accent.withAlpha(28),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.arvo(size: 16, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.arvo(size: 12, color: AppColors.navInactive)),
                ],
              ),
            ),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.warning,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badge',
                  style: AppText.arvo(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.greenDeep,
                  ),
                ),
              ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}
