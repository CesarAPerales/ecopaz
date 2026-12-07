import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/outlined_pill.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/services/ecopaz_api.dart';
import '../pickup/my_pickups_screen.dart';
import '../pickup/pickup_screen.dart';
import '../recyclers/recycler_directory_screen.dart';
import '../report/report_screen.dart';
import '../reports/my_reports_screen.dart';
import 'nearest_point_screen.dart';

/// Inicio del vecino (mockup 2): cuatro accesos en zigzag + sus reportes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.active = true});

  /// `true` cuando esta pestaña está visible (para refrescar al volver).
  final bool active;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _toConfirm = 0;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) _loadPending();
  }

  /// Cuántos de mis reportes esperan mi confirmación.
  Future<void> _loadPending() async {
    try {
      final reports = await EcoPazApi.instance.myReports();
      if (!mounted) return;
      setState(() => _toConfirm = reports.where((r) => r.status == 'por_confirmar').length);
    } on Object {
      // Sin conexión: simplemente no se muestra el aviso.
    }
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) _loadPending();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ScreenHeader(),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = constraints.maxWidth * 0.66;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                child: Column(
                  children: [
                    _MenuCard(
                      width: cardWidth,
                      alignment: Alignment.centerLeft,
                      asset: AppAssets.iconSearch,
                      label: 'Punto de reciclaje más cercano',
                      onTap: () => _push(const NearestPointScreen()),
                    ),
                    _MenuCard(
                      width: cardWidth,
                      alignment: Alignment.centerRight,
                      asset: AppAssets.iconCamera,
                      label: 'Reporta basura',
                      onTap: () => _push(const ReportScreen()),
                    ),
                    _MenuCard(
                      width: cardWidth,
                      alignment: Alignment.centerLeft,
                      asset: AppAssets.iconTruck,
                      label: 'Solicita recolección',
                      onTap: () => _push(const PickupScreen()),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        SecondaryButton(
                          label: _toConfirm > 0 ? 'Mis reportes ($_toConfirm por confirmar)' : 'Mis reportes',
                          icon: Icons.fact_check_outlined,
                          onPressed: () => _push(const MyReportsScreen()),
                        ),
                        SecondaryButton(
                          label: 'Mis solicitudes',
                          icon: Icons.local_shipping_outlined,
                          onPressed: () => _push(const MyPickupsScreen()),
                        ),
                        SecondaryButton(
                          label: 'Recicladores',
                          icon: Icons.recycling_outlined,
                          onPressed: () => _push(const RecyclerDirectoryScreen()),
                        ),
                      ],
                    ),
                    if (_toConfirm > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          'Un operador atendió tu reporte: confírmalo y califica el servicio.',
                          textAlign: TextAlign.center,
                          style: AppText.arvo(size: 12, color: AppColors.accent),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.width,
    required this.alignment,
    required this.asset,
    required this.label,
    required this.onTap,
  });

  final double width;
  final Alignment alignment;
  final String asset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Align(
        alignment: alignment,
        child: SizedBox(
          width: width,
          height: 108,
          child: OutlinedPill(
            onTap: onTap,
            radius: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                SizedBox(
                  width: 62,
                  child: Image.asset(
                    asset,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.arvo(size: 18, height: 1.25),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
