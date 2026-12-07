import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/stars.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/operator_tasks.dart';
import '../../data/models/rating_info.dart';
import '../../data/services/ecopaz_api.dart';

/// Desempeño de los operadores y todas las calificaciones (con quién calificó).
class AdminOperatorsScreen extends StatefulWidget {
  const AdminOperatorsScreen({super.key});

  @override
  State<AdminOperatorsScreen> createState() => _AdminOperatorsScreenState();
}

class _AdminOperatorsScreenState extends State<AdminOperatorsScreen> {
  List<OperatorStats>? _operators;
  List<RatingInfo>? _ratings;
  String? _error;
  int _tab = 0; // 0 = operadores, 1 = calificaciones
  bool _onlyPending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<Object>([
        EcoPazApi.instance.adminOperators(),
        EcoPazApi.instance.adminRatings(),
      ]);
      if (!mounted) return;
      setState(() {
        _operators = results[0] as List<OperatorStats>;
        _ratings = results[1] as List<RatingInfo>;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_operators == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _toggleReviewed(RatingInfo r) async {
    try {
      await EcoPazApi.instance.reviewRating(r.id, reviewed: !r.reviewed);
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Operadores y calificaciones', child: _body());
  }

  Widget _body() {
    final operators = _operators;
    final ratings = _ratings;
    if (operators == null || ratings == null) {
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

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: _TabButton(
                  label: 'Operadores',
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TabButton(
                  label: 'Calificaciones',
                  selected: _tab == 1,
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
            child: _tab == 0 ? _operatorsList(operators) : _ratingsList(ratings),
          ),
        ),
      ],
    );
  }

  Widget _operatorsList(List<OperatorStats> operators) {
    if (operators.isEmpty) {
      return ListView(children: const [SizedBox(height: 60), EmptyView(message: 'Todavía no hay operadores.')]);
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: operators.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, i) {
        final o = operators[i];
        final hours = o.avgResolutionHours;
        final highReopen = o.reopenRate >= 20;
        return OutlinedPill(
          radius: 26,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(o.name, style: AppText.arvo(size: 16, weight: FontWeight.w700)),
                  ),
                  if (!o.active)
                    Text('Desactivado', style: AppText.arvo(size: 11, color: AppColors.error)),
                ],
              ),
              Text(
                o.zones.isEmpty ? 'Sin zonas asignadas' : o.zones.join(', '),
                style: AppText.arvo(size: 12, color: AppColors.navInactive),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  StarRating(value: o.rating.average ?? 0, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    o.rating.count == 0
                        ? 'Sin calificaciones'
                        : '${o.rating.average!.toStringAsFixed(1)} (${o.rating.count})',
                    style: AppText.arvo(size: 13),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _stat('Resueltos', '${o.resolved}'),
                  _stat('Reabiertos', '${o.reopenRate}%', warn: highReopen),
                  _stat('Tiempo medio', hours == null ? '—' : '${hours.toStringAsFixed(1)} h'),
                  _stat('Activas', '${o.activeTasks}'),
                ],
              ),
              if (o.rating.count > 0 && o.rating.count < 5)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Pocas calificaciones: el promedio todavía no es confiable.',
                    style: AppText.arvo(size: 11, color: AppColors.warning),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String label, String value, {bool warn = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppText.arvo(
            size: 16,
            weight: FontWeight.w700,
            color: warn ? AppColors.warning : Colors.white,
          ),
        ),
        Text(label, style: AppText.arvo(size: 11, color: AppColors.navInactive)),
      ],
    );
  }

  Widget _ratingsList(List<RatingInfo> ratings) {
    final shown = _onlyPending ? ratings.where((r) => !r.reviewed).toList() : ratings;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppChoiceChip(
            label: 'Solo pendientes de revisión',
            selected: _onlyPending,
            onSelected: (on) => setState(() => _onlyPending = on),
          ),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          const EmptyView(message: 'No hay calificaciones para mostrar.', icon: Icons.star_border_rounded)
        else
          for (final r in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: OutlinedPill(
                radius: 24,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StarRating(value: r.stars.toDouble(), size: 18),
                        const Spacer(),
                        Text(timeAgo(r.createdAt), style: AppText.arvo(size: 11, color: AppColors.navInactive)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${r.raterName ?? 'Vecino'} calificó a ${r.operatorName ?? 'operador'}',
                      style: AppText.arvo(size: 13, weight: FontWeight.w700),
                    ),
                    if (r.tags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          r.tags.map((t) => ratingTagLabels[t] ?? t).join(' · '),
                          style: AppText.arvo(size: 11, color: AppColors.navInactive),
                        ),
                      ),
                    if (r.comment.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('"${r.comment}"', style: AppText.arvo(size: 13, height: 1.3)),
                      ),
                    if (r.appealText != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Respuesta del operador: ${r.appealText}',
                          style: AppText.arvo(size: 12, color: AppColors.warning, height: 1.3),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            r.reviewed ? 'Revisada' : 'Pendiente de revisión',
                            style: AppText.arvo(size: 12, color: AppColors.navInactive),
                          ),
                        ),
                        Switch(
                          value: r.reviewed,
                          activeThumbColor: AppColors.progressGreen,
                          onChanged: (_) => _toggleReviewed(r),
                        ),
                      ],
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
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.progressGreen : Colors.black.withAlpha(30),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: selected ? AppColors.outline : Colors.white54, width: 2),
        ),
        child: Text(
          label,
          style: AppText.arvo(
            size: 14,
            weight: FontWeight.w700,
            color: selected ? AppColors.outline : Colors.white,
          ),
        ),
      ),
    );
  }
}
