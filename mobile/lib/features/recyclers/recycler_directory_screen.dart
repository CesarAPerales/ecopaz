import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/stars.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/recycler.dart';
import '../../data/services/ecopaz_api.dart';
import '../reports/review_sheet.dart';

/// Directorio público de recicladores APROBADOS. El vecino los ve y los
/// contacta por WhatsApp o teléfono (el número lo registró cada reciclador).
class RecyclerDirectoryScreen extends StatefulWidget {
  const RecyclerDirectoryScreen({super.key});

  @override
  State<RecyclerDirectoryScreen> createState() => _RecyclerDirectoryScreenState();
}

class _RecyclerDirectoryScreenState extends State<RecyclerDirectoryScreen> {
  List<Recycler>? _items;
  String? _error;
  String? _material; // filtro por material (null = todos)

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await EcoPazApi.instance.recyclers();
      if (!mounted) return;
      setState(() {
        _items = list.where((r) => r.status == 'aprobado').toList();
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_items == null) setState(() => _error = e.toString());
    }
  }

  /// Arma el número en formato internacional (Bolivia +591) y abre WhatsApp.
  Future<void> _whatsapp(Recycler r) async {
    final digits = r.phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final intl = digits.startsWith('591') ? digits : (digits.length <= 8 ? '591$digits' : digits);
    final uri = Uri.parse(
      'https://wa.me/$intl?text=${Uri.encodeComponent('Hola, te contacto desde EcoPaz para una recolección.')}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (ok || !mounted) return;
    showAppSnack(context, 'No se pudo abrir WhatsApp.', error: true);
  }

  Future<void> _call(Recycler r) async {
    final digits = r.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return;
    final uri = Uri.parse('tel:$digits');
    final ok = await launchUrl(uri);
    if (ok || !mounted) return;
    showAppSnack(context, 'No se pudo iniciar la llamada.', error: true);
  }

  /// El vecino califica al reciclador (estrellas + comentario).
  Future<void> _rate(Recycler r) async {
    final result = await showReviewSheet(
      context,
      title: 'Califica a ${r.name}',
      askResolved: false,
    );
    if (result == null || !mounted) return;
    try {
      await EcoPazApi.instance.rateRecycler(r.id, stars: result.stars, comment: result.comment);
    } on Object catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.toString(), error: true);
      return;
    }
    await _load();
    if (!mounted) return;
    showAppSnack(context, '¡Gracias por tu calificación!');
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: 'Recicladores', child: _body());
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

    final shown =
        _material == null ? items : items.where((r) => r.materials.contains(_material)).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppChoiceChip(
                label: 'Todos',
                selected: _material == null,
                onSelected: (_) => setState(() => _material = null),
              ),
              for (final c in WasteCategory.recyclable)
                AppChoiceChip(
                  label: c.label,
                  icon: c.icon,
                  selected: _material == c.key,
                  onSelected: (_) => setState(() => _material = c.key),
                ),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const EmptyView(
                  message: 'Aún no hay recicladores aprobados en esta categoría.',
                  icon: Icons.recycling_outlined,
                )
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
                      final materials = r.materials.map((m) => WasteCategory.fromKey(m).label).join(', ');
                      return OutlinedPill(
                        radius: 24,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name, style: AppText.arvo(size: 16, weight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(
                              'Zona: ${r.zone}',
                              style: AppText.arvo(size: 12, color: AppColors.navInactive),
                            ),
                            Text(
                              'Recicla: $materials',
                              style: AppText.arvo(size: 12, color: AppColors.navInactive),
                            ),
                            if (r.experience.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  r.experience,
                                  style: AppText.arvo(size: 12, color: Colors.white70),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(
                                children: [
                                  if (r.ratingCount > 0) ...[
                                    StarRating(value: r.ratingAverage ?? 0, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${r.ratingAverage!.toStringAsFixed(1)} (${r.ratingCount})',
                                      style: AppText.arvo(size: 12, color: AppColors.navInactive),
                                    ),
                                  ] else
                                    Text(
                                      'Sin calificaciones todavía',
                                      style: AppText.arvo(size: 12, color: AppColors.navInactive),
                                    ),
                                  if (r.myStars != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      '· tu nota: ${r.myStars}',
                                      style: AppText.arvo(size: 11, weight: FontWeight.w700, color: AppColors.accent),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => _whatsapp(r),
                                  icon: const Icon(Icons.chat_rounded, size: 20),
                                  label: const Text('WhatsApp'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.progressGreen,
                                    foregroundColor: AppColors.outline,
                                    shape: const StadiumBorder(
                                      side: BorderSide(color: AppColors.outline, width: 2),
                                    ),
                                    minimumSize: const Size(0, 46),
                                    padding: const EdgeInsets.symmetric(horizontal: 18),
                                    textStyle: AppText.arvo(size: 14, weight: FontWeight.w700),
                                  ),
                                ),
                                SecondaryButton(
                                  label: 'Llamar',
                                  icon: Icons.call_rounded,
                                  onPressed: () => _call(r),
                                ),
                                SecondaryButton(
                                  label: r.myStars == null ? 'Calificar' : 'Editar nota',
                                  icon: Icons.star_rounded,
                                  onPressed: () => _rate(r),
                                ),
                              ],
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
