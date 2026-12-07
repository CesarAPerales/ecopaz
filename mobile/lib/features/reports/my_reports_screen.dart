import 'package:flutter/material.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/report.dart';
import '../../data/services/ecopaz_api.dart';
import 'report_detail_screen.dart';

/// Los reportes que hice, con su estado. Aquí el vecino confirma y califica.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  List<Report>? _reports;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await EcoPazApi.instance.myReports();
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
    return SubPageScaffold(title: 'Mis reportes', child: _body());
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
    if (reports.isEmpty) {
      return const EmptyView(
        message: 'Todavía no hiciste ningún reporte.',
        icon: Icons.fact_check_outlined,
      );
    }
    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: reports.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final r = reports[i];
          final category = WasteCategory.fromKey(r.category);
          final needsMe = r.status == 'por_confirmar';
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
                if (r.address.isNotEmpty || r.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      r.address.isNotEmpty ? r.address : r.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.arvo(size: 13, color: AppColors.navInactive),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  timeAgo(r.createdAt),
                  style: AppText.arvo(size: 11, color: AppColors.navInactive),
                ),
                if (needsMe)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.touch_app_rounded, size: 18, color: AppColors.accent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Necesita tu confirmación',
                            style: AppText.arvo(size: 13, weight: FontWeight.w700, color: AppColors.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
