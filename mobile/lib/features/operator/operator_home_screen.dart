import 'package:flutter/material.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/operator_tasks.dart';
import '../../data/models/pickup.dart';
import '../../data/models/report.dart';
import '../../data/services/auth_session.dart';
import '../../data/services/ecopaz_api.dart';
import '../pickup/pickup_detail_screen.dart';
import '../report/report_screen.dart';
import '../reports/report_detail_screen.dart';

/// Inicio del operador: sus tareas y las disponibles en sus zonas.
class OperatorHomeScreen extends StatefulWidget {
  const OperatorHomeScreen({super.key, required this.active});

  /// `true` cuando esta pestaña está visible (para refrescar al volver).
  final bool active;

  @override
  State<OperatorHomeScreen> createState() => _OperatorHomeScreenState();
}

class _OperatorHomeScreenState extends State<OperatorHomeScreen> {
  OperatorTasks? _tasks;
  String? _error;
  int _tab = 0; // 0 = mis tareas, 1 = disponibles

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant OperatorHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) _load();
  }

  Future<void> _load() async {
    try {
      final tasks = await EcoPazApi.instance.operatorTasks();
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_tasks == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _openReport(Report r) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReportDetailScreen(reportId: r.id)),
    );
    if (mounted) _load();
  }

  Future<void> _openPickup(Pickup p) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PickupDetailScreen(pickupId: p.id)),
    );
    if (mounted) _load();
  }

  Future<void> _newReport() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ReportScreen()),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final name = AuthSession.user.value?.name ?? '';
    return Column(
      children: [
        ScreenHeader(
          trailing: IconButton(
            tooltip: 'Reportar basura que veas',
            onPressed: _newReport,
            icon: const Icon(Icons.add_a_photo_rounded, color: AppColors.accent, size: 28),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 2, 22, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? 'Hola' : 'Hola, $name',
                style: AppText.arvo(size: 23, weight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                _tasks == null
                    ? 'Tus tareas de recolección'
                    : (_tasks!.zones.isEmpty
                        ? 'Aún no tienes zonas asignadas'
                        : 'Tus zonas: ${_tasks!.zones.join(', ')}'),
                style: AppText.arvo(size: 13, color: AppColors.navInactive),
              ),
            ],
          ),
        ),
        Expanded(child: _content()),
      ],
    );
  }

  Widget _content() {
    final tasks = _tasks;
    if (tasks == null) {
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

    final mine = _tab == 0;
    final reports = mine ? tasks.reportsMine : tasks.reportsAvailable;
    final pickups = mine ? tasks.pickupsMine : tasks.pickupsAvailable;
    final empty = reports.isEmpty && pickups.isEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: _TabButton(
                  label: 'Mis tareas (${tasks.mineCount})',
                  selected: mine,
                  onTap: () => setState(() => _tab = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TabButton(
                  label: 'Disponibles (${tasks.availableCount})',
                  selected: !mine,
                  onTap: () => setState(() => _tab = 1),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.greenDeep,
            backgroundColor: Colors.white,
            onRefresh: _load,
            child: empty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 60),
                      EmptyView(
                        message: mine
                            ? 'No tienes tareas en curso.\nToma una de la pestaña "Disponibles".'
                            : 'No hay tareas disponibles en tus zonas.',
                        icon: mine ? Icons.inbox_rounded : Icons.celebration_rounded,
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: [
                      for (final r in reports)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _ReportTaskCard(report: r, onTap: () => _openReport(r)),
                        ),
                      for (final p in pickups)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _PickupTaskCard(pickup: p, onTap: () => _openPickup(p)),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        height: 46,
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
            size: 13,
            weight: FontWeight.w700,
            color: selected ? AppColors.inkOnAccent : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ReportTaskCard extends StatelessWidget {
  const _ReportTaskCard({required this.report, required this.onTap});

  final Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = WasteCategory.fromKey(report.category);
    return OutlinedPill(
      radius: 26,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(category.icon, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${category.label} · ${report.zone}',
                  style: AppText.arvo(size: 16, weight: FontWeight.w700),
                ),
              ),
              StatusChip(status: report.status),
            ],
          ),
          if (report.address.isNotEmpty || report.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                report.address.isNotEmpty ? report.address : report.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.arvo(size: 13, color: AppColors.navInactive),
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(timeAgo(report.createdAt), style: AppText.arvo(size: 11, color: AppColors.navInactive)),
              if (report.priority > 1) ...[
                const SizedBox(width: 10),
                const Icon(Icons.groups_rounded, size: 14, color: AppColors.warning),
                const SizedBox(width: 4),
                Text(
                  '${report.supportCount} apoyos',
                  style: AppText.arvo(size: 11, weight: FontWeight.w700, color: AppColors.warning),
                ),
              ],
              if (report.reopenedCount > 0) ...[
                const SizedBox(width: 10),
                Text(
                  'Reabierto',
                  style: AppText.arvo(size: 11, weight: FontWeight.w700, color: AppColors.error),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PickupTaskCard extends StatelessWidget {
  const _PickupTaskCard({required this.pickup, required this.onTap});

  final Pickup pickup;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final materials = pickup.materials.map((m) => WasteCategory.fromKey(m).label).join(', ');
    return OutlinedPill(
      radius: 26,
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping_rounded, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Recolección · ${pickup.zone}',
                  style: AppText.arvo(size: 16, weight: FontWeight.w700),
                ),
              ),
              StatusChip(status: pickup.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            pickup.address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.arvo(size: 13, color: AppColors.navInactive),
          ),
          Text(
            pickup.scheduledFor != null
                ? '$materials · ${formatDate(pickup.scheduledFor)}'
                : materials,
            style: AppText.arvo(size: 12, color: AppColors.navInactive),
          ),
        ],
      ),
    );
  }
}
