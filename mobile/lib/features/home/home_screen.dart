import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_action_card.dart';
import '../../core/widgets/app_inputs.dart';
import '../../core/widgets/screen_header.dart';
import '../../data/services/ecopaz_api.dart';
import '../pickup/my_pickups_screen.dart';
import '../pickup/pickup_screen.dart';
import '../recyclers/recycler_directory_screen.dart';
import '../report/report_screen.dart';
import '../reports/my_reports_screen.dart';
import 'nearest_point_screen.dart';

/// Inicio del vecino: saludo + accesos principales en tarjetas modernas.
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mantén tu ciudad limpia',
                        style: AppText.arvo(size: 23, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '¿Qué quieres hacer hoy?',
                        style: AppText.arvo(size: 14, color: AppColors.navInactive),
                      ),
                    ],
                  ),
                ),
                AppActionCard(
                  icon: Icons.near_me_rounded,
                  title: 'Punto de reciclaje más cercano',
                  subtitle: 'Encuentra el contenedor más cercano a ti',
                  onTap: () => _push(const NearestPointScreen()),
                ),
                AppActionCard(
                  icon: Icons.add_a_photo_rounded,
                  title: 'Reporta basura',
                  subtitle: 'Toma una foto y marca el lugar en el mapa',
                  onTap: () => _push(const ReportScreen()),
                ),
                AppActionCard(
                  icon: Icons.local_shipping_rounded,
                  title: 'Solicita recolección',
                  subtitle: 'Pide que recojan tus residuos',
                  onTap: () => _push(const PickupScreen()),
                ),
                const SizedBox(height: 10),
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
                    padding: const EdgeInsets.only(top: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Un operador atendió tu reporte: confírmalo y califica el servicio.',
                            style: AppText.arvo(size: 12.5, color: AppColors.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
