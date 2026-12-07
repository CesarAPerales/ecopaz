import 'package:flutter/material.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/recycler.dart';
import '../../data/services/ecopaz_api.dart';

/// Verificar (aprobar o rechazar) las postulaciones de recicladores.
class ManageRecyclersScreen extends StatefulWidget {
  const ManageRecyclersScreen({super.key});

  @override
  State<ManageRecyclersScreen> createState() => _ManageRecyclersScreenState();
}

class _ManageRecyclersScreenState extends State<ManageRecyclersScreen> {
  List<Recycler>? _items;
  String? _error;
  String? _filter = 'pendiente';
  String? _busyId;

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
        _items = list;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_items == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _setStatus(Recycler r, String status) async {
    if (_busyId != null) return;
    setState(() => _busyId = r.id);
    try {
      await EcoPazApi.instance.setRecyclerStatus(r.id, status);
      await _load();
    } on Object catch (e) {
      if (mounted) showAppSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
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

    int count(String s) => items.where((r) => r.status == s).length;
    final shown = _filter == null ? [...items] : items.where((r) => r.status == _filter).toList();
    // En "Aprobados", el mejor calificado va arriba (ranking de eficiencia).
    if (_filter == 'aprobado') {
      shown.sort((a, b) => (b.ratingAverage ?? -1).compareTo(a.ratingAverage ?? -1));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppChoiceChip(
                label: 'Pendientes (${count('pendiente')})',
                selected: _filter == 'pendiente',
                onSelected: (_) => setState(() => _filter = 'pendiente'),
              ),
              AppChoiceChip(
                label: 'Aprobados (${count('aprobado')})',
                selected: _filter == 'aprobado',
                onSelected: (_) => setState(() => _filter = 'aprobado'),
              ),
              AppChoiceChip(
                label: 'Rechazados (${count('rechazado')})',
                selected: _filter == 'rechazado',
                onSelected: (_) => setState(() => _filter = 'rechazado'),
              ),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const EmptyView(message: 'No hay recicladores en esta lista.', icon: Icons.person_off_outlined)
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
                      final materials =
                          r.materials.map((m) => WasteCategory.fromKey(m).label).join(', ');
                      final busy = _busyId == r.id;
                      return OutlinedPill(
                        radius: 24,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name, style: AppText.arvo(size: 16, weight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(
                              '${r.phone} · ${r.zone}',
                              style: AppText.arvo(size: 12, color: AppColors.navInactive),
                            ),
                            Text(
                              materials,
                              style: AppText.arvo(size: 12, color: AppColors.navInactive),
                            ),
                            if ((r.ci ?? '').isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'CI: ${r.ci}',
                                  style: AppText.arvo(size: 12, color: AppColors.navInactive),
                                ),
                              ),
                            if (r.experience.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Experiencia: ${r.experience}',
                                  style: AppText.arvo(size: 12, color: Colors.white70),
                                ),
                              ),
                            if (r.status == 'aprobado')
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.star_rounded, size: 15, color: AppColors.warning),
                                    const SizedBox(width: 4),
                                    Text(
                                      r.ratingCount > 0
                                          ? '${r.ratingAverage!.toStringAsFixed(1)} · ${r.ratingCount} calificaciones de vecinos'
                                          : 'Sin calificaciones de vecinos',
                                      style: AppText.arvo(size: 12, color: AppColors.navInactive),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 10),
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
                                  if (r.status != 'aprobado')
                                    PrimaryChipButton(
                                      label: 'Aprobar',
                                      icon: Icons.check_rounded,
                                      onTap: () => _setStatus(r, 'aprobado'),
                                    ),
                                  if (r.status != 'rechazado')
                                    SecondaryButton(
                                      label: 'Rechazar',
                                      icon: Icons.close_rounded,
                                      onPressed: () => _setStatus(r, 'rechazado'),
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

/// Botón verde compacto (para listas).
class PrimaryChipButton extends StatelessWidget {
  const PrimaryChipButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.progressGreen,
        foregroundColor: AppColors.outline,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.outline, width: 2)),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: AppText.arvo(size: 14, weight: FontWeight.w700),
      ),
    );
  }
}
