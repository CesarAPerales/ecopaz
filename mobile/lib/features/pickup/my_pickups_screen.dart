import 'package:flutter/material.dart';

import '../../core/constants/waste_categories.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_chip.dart';
import '../../core/widgets/sub_page_scaffold.dart';
import '../../data/models/pickup.dart';
import '../../data/services/ecopaz_api.dart';
import 'pickup_detail_screen.dart';

/// Lista de recolecciones. El vecino ve las suyas; el admin ve todas.
class MyPickupsScreen extends StatefulWidget {
  const MyPickupsScreen({super.key, this.title = 'Mis solicitudes'});

  final String title;

  @override
  State<MyPickupsScreen> createState() => _MyPickupsScreenState();
}

class _MyPickupsScreenState extends State<MyPickupsScreen> {
  List<Pickup>? _pickups;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await EcoPazApi.instance.pickups();
      if (!mounted) return;
      setState(() {
        _pickups = list;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_pickups == null) setState(() => _error = e.toString());
    }
  }

  Future<void> _open(Pickup p) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PickupDetailScreen(pickupId: p.id)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(title: widget.title, child: _body());
  }

  Widget _body() {
    final pickups = _pickups;
    if (pickups == null) {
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
    if (pickups.isEmpty) {
      return const EmptyView(
        message: 'No hay solicitudes de recolección.',
        icon: Icons.local_shipping_outlined,
      );
    }
    return RefreshIndicator(
      color: AppColors.greenDeep,
      backgroundColor: Colors.white,
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: pickups.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) {
          final p = pickups[i];
          final materials = p.materials.map((m) => WasteCategory.fromKey(m).label).join(', ');
          final needsRating = p.status == 'completada' && p.rating == null && p.requesterName == null;
          return OutlinedPill(
            radius: 26,
            onTap: () => _open(p),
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
                        p.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.arvo(size: 16, weight: FontWeight.w700),
                      ),
                    ),
                    StatusChip(status: p.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$materials · ${p.zone}',
                  style: AppText.arvo(size: 13, color: AppColors.navInactive),
                ),
                if (p.scheduledFor != null)
                  Text(
                    'Fecha: ${formatDate(p.scheduledFor)}',
                    style: AppText.arvo(size: 12, color: AppColors.navInactive),
                  ),
                const SizedBox(height: 4),
                Text(timeAgo(p.createdAt), style: AppText.arvo(size: 11, color: AppColors.navInactive)),
                if (needsRating)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Cuéntanos cómo fue el servicio',
                      style: AppText.arvo(size: 13, weight: FontWeight.w700, color: AppColors.accent),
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
