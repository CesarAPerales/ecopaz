import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/app_bottom_nav.dart';
import '../core/widgets/gradient_background.dart';
import '../data/services/auth_session.dart';
import '../data/services/ecopaz_api.dart';
import '../features/admin/admin_home_screen.dart';
import '../features/home/home_screen.dart';
import '../features/map/map_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/operator/operator_home_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/report/report_screen.dart';

/// Contenedor principal con la barra de navegación inferior.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// Las pestañas se crean la primera vez que se visitan.
  final Set<int> _visited = {0};

  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    try {
      final list = await EcoPazApi.instance.notifications();
      if (!mounted) return;
      setState(() => _unread = list.where((n) => !n.read).length);
    } catch (_) {
      // Sin conexión: simplemente no se muestra el contador.
    }
  }

  void _select(int index) {
    if (index == 2) {
      // Botón central: acción rápida para reportar basura (no es una pestaña).
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ReportScreen()),
      );
      return;
    }
    if (index == _index) return;
    setState(() {
      _index = index;
      _visited.add(index);
    });
    if (index != 3) _refreshUnread();
  }

  Widget _page(int i) {
    if (!_visited.contains(i)) return const SizedBox.shrink();
    final role = AuthSession.user.value?.role;
    switch (i) {
      case 0:
        // Cada rol tiene su propio inicio.
        if (role == 'operador') return OperatorHomeScreen(active: _index == 0);
        if (role == 'admin') return AdminHomeScreen(active: _index == 0);
        return HomeScreen(active: _index == 0);
      case 1:
        return const MapScreen();
      case 3:
        return NotificationsScreen(
          active: _index == 3,
          onUnreadChanged: (count) {
            if (mounted && count != _unread) setState(() => _unread = count);
          },
        );
      default:
        return ProfileScreen(active: _index == 4);
    }
  }

  @override
  Widget build(BuildContext context) {
    // El botón central (reportar basura) es solo para el vecino.
    final isVecino = (AuthSession.user.value?.role ?? 'vecino') == 'vecino';
    return Scaffold(
      backgroundColor: AppColors.blueDeep,
      body: GradientBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: List<Widget>.generate(5, _page),
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        unreadCount: _unread,
        onTap: _select,
        showCenter: isVecino,
      ),
    );
  }
}
