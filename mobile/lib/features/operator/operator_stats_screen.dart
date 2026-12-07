import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/reason_dialog.dart';
import '../../core/widgets/stars.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/operator_tasks.dart';
import '../../data/models/rating_info.dart';
import '../../data/services/ecopaz_api.dart';

/// "Mi desempeño": métricas y calificaciones (sin el nombre de quien calificó).
class OperatorStatsScreen extends StatefulWidget {
  const OperatorStatsScreen({super.key});

  @override
  State<OperatorStatsScreen> createState() => _OperatorStatsScreenState();
}

class _OperatorStatsScreenState extends State<OperatorStatsScreen> {
  OperatorStats? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats = await EcoPazApi.instance.operatorStats();
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_stats == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _appeal(RatingInfo rating) async {
    final text = await askReason(
      context,
      title: 'Explica tu versión',
      hint: 'Ej: el vecino no estaba, el lugar era inaccesible',
      confirmLabel: 'Enviar',
    );
    if (text == null) return;
    try {
      await EcoPazApi.instance.appealRating(rating.id, text);
      if (mounted) showAppSnack(context, 'Tu respuesta fue enviada al administrador.');
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Mi desempeño', child: _body());
  }

  Widget _body() {
    final stats = _stats;
    if (stats == null) {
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

    final rating = stats.rating;
    final hours = stats.avgResolutionHours;
    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          OutlinedPill(
            radius: 26,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  rating.average == null ? '—' : rating.average!.toStringAsFixed(1),
                  style: AppText.arvo(size: 40, weight: FontWeight.w700),
                ),
                StarRating(value: rating.average ?? 0, size: 26),
                const SizedBox(height: 4),
                Text(
                  rating.count == 0
                      ? 'Aún no tienes calificaciones'
                      : 'Basado en ${rating.count} ${rating.count == 1 ? 'calificación' : 'calificaciones'}',
                  style: AppText.arvo(size: 12, color: AppColors.navInactive),
                ),
                if (rating.count > 0) ...[
                  const SizedBox(height: 14),
                  for (var s = 5; s >= 1; s--) _DistributionBar(
                    stars: s,
                    count: rating.distribution[s] ?? 0,
                    total: rating.count,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _Metric(value: '${stats.resolved}', label: 'Resueltos')),
              const SizedBox(width: 10),
              Expanded(child: _Metric(value: '${stats.reopenRate}%', label: 'Reabiertos')),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  value: hours == null ? '—' : '${hours.toStringAsFixed(1)} h',
                  label: 'Tiempo medio',
                ),
              ),
            ],
          ),
          if (rating.tags.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('Lo que dicen de ti', style: AppText.arvo(size: 15, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in rating.tags.entries)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white54),
                    ),
                    child: Text(
                      '${ratingTagLabels[entry.key] ?? entry.key} · ${entry.value}',
                      style: AppText.arvo(size: 12),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Text('Últimas calificaciones', style: AppText.arvo(size: 15, weight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (stats.recent.isEmpty)
            Text('Todavía no hay calificaciones.', style: AppText.arvo(size: 13, color: AppColors.navInactive))
          else
            for (final r in stats.recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutlinedPill(
                  radius: 22,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StarRating(value: r.stars.toDouble(), size: 16),
                          const Spacer(),
                          Text(
                            timeAgo(r.createdAt),
                            style: AppText.arvo(size: 11, color: AppColors.navInactive),
                          ),
                        ],
                      ),
                      if (r.comment.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('"${r.comment}"', style: AppText.arvo(size: 13, height: 1.3)),
                        ),
                      if (r.tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            r.tags.map((t) => ratingTagLabels[t] ?? t).join(' · '),
                            style: AppText.arvo(size: 11, color: AppColors.navInactive),
                          ),
                        ),
                      if (r.appealText != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Tu respuesta: ${r.appealText}',
                            style: AppText.arvo(size: 12, color: AppColors.warning, height: 1.3),
                          ),
                        ),
                      if (r.appealText == null && r.stars <= 3)
                        TextButton.icon(
                          onPressed: () => _appeal(r),
                          icon: const Icon(Icons.reply_rounded, size: 18),
                          label: Text(
                            'Explicar mi versión',
                            style: AppText.arvo(size: 13, color: AppColors.accent),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.stars, required this.count, required this.total});

  final int stars;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 18, child: Text('$stars', style: AppText.arvo(size: 12))),
          const Icon(Icons.star_rounded, size: 14, color: Color(0xFFFFC857)),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                backgroundColor: Colors.black26,
                color: AppColors.progressGreen,
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text('$count', textAlign: TextAlign.end, style: AppText.arvo(size: 12)),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return OutlinedPill(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      child: Column(
        children: [
          Text(value, style: AppText.arvo(size: 20, weight: FontWeight.w700)),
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
