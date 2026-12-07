import 'package:flutter/material.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/report.dart';
import '../../data/services/ecopaz_api.dart';
import '../reports/report_detail_screen.dart';

/// Lista de todos los reportes con filtro por estado. Al tocar uno se abre el
/// detalle, donde el administrador puede asignarlo o invalidarlo.
class ManageReportsScreen extends StatefulWidget {
  const ManageReportsScreen({super.key});

  @override
  State<ManageReportsScreen> createState() => _ManageReportsScreenState();
}

class _ManageReportsScreenState extends State<ManageReportsScreen> {
  static const List<String> _statuses = [
    'pendiente',
    'reabierto',
    'no_resuelto',
    'asignado',
    'en_camino',
    'por_confirmar',
    'cerrado',
    'invalido',
  ];

  List<Report>? _reports;
  String? _error;
  String? _filter; // null = todos

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await EcoPazApi.instance.reports();
      if (!mounted) return;
      setState(() {
        _reports = list;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_reports == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _open(Report r) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReportDetailScreen(reportId: r.id)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Reportes', child: _body());
  }

  Widget _body() {
    final reports = _reports;
    if (reports == null) {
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

    final shown =
        _filter == null ? reports : reports.where((r) => r.status == _filter).toList();

    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              AppChoiceChip(
                label: 'Todos (${reports.length})',
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final s in _statuses)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: AppChoiceChip(
                    label: '${statusLabel(s)} (${reports.where((r) => r.status == s).length})',
                    selected: _filter == s,
                    onSelected: (_) => setState(() => _filter = s),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: shown.isEmpty
              ? const EmptyView(message: 'No hay reportes con este estado.')
              : RefreshIndicator(
                  color: AppColors.greenDeep,
                  backgroundColor: Colors.white,
                  onRefresh: _load,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (_, i) {
                      final r = shown[i];
                      final category = WasteCategory.fromKey(r.category);
                      return OutlinedPill(
                        radius: 26,
                        onTap: () => _open(r),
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
                                    '${category.label} · ${r.zone}',
                                    style: AppText.arvo(size: 16, weight: FontWeight.w700),
                                  ),
                                ),
                                StatusChip(status: r.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              [
                                if (r.reporterName != null) r.reporterName!,
                                if (r.assigneeName != null) 'Atiende: ${r.assigneeName}',
                                timeAgo(r.createdAt),
                              ].join(' · '),
                              style: AppText.arvo(size: 12, color: AppColors.navInactive),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
