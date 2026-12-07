import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Barra inferior: Inicio · Mapa · [botón central de reciclaje] · Avisos · Perfil.
///
/// Índices: 0 inicio, 1 mapa, 2 reciclaje (centro), 3 notificaciones, 4 perfil.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadCount = 0,
    this.showCenter = true,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadCount;

  /// El botón central (reportar basura) solo lo ve el vecino.
  final bool showCenter;

  static const double _barHeight = 74;
  static const double _buttonSize = 78;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final totalHeight = _barHeight + _buttonSize / 2 + bottomInset;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _barHeight + bottomInset,
            child: Container(
              padding: EdgeInsets.only(bottom: bottomInset),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(46),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
                border: Border.all(color: Colors.white.withAlpha(30)),
              ),
              child: Row(
                children: [
                  _NavItem(
                    icon: Icons.home_rounded,
                    label: 'Inicio',
                    active: currentIndex == 0,
                    onTap: () => onTap(0),
                  ),
                  _NavItem(
                    icon: Icons.location_on_rounded,
                    label: 'Mapa',
                    active: currentIndex == 1,
                    onTap: () => onTap(1),
                  ),
                  if (showCenter) const SizedBox(width: _buttonSize + 8),
                  _NavItem(
                    icon: Icons.notifications_rounded,
                    label: 'Avisos',
                    active: currentIndex == 3,
                    badge: unreadCount,
                    onTap: () => onTap(3),
                  ),
                  _NavItem(
                    icon: Icons.person_rounded,
                    label: 'Perfil',
                    active: currentIndex == 4,
                    onTap: () => onTap(4),
                  ),
                ],
              ),
            ),
          ),
          if (showCenter)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Center(
                child: _CenterButton(
                  active: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.accent : AppColors.navInactive;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: 34,
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: active ? 40 : 36, color: color),
                if (badge > 0)
                  Positioned(
                    right: -4,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

class _CenterButton extends StatelessWidget {
  const _CenterButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: 'Reportar basura',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: AppBottomNav._buttonSize,
          height: AppBottomNav._buttonSize,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.black,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.accent,
              width: active ? 5 : 4,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withAlpha(active ? 140 : 70),
                blurRadius: active ? 18 : 10,
              ),
            ],
          ),
          child: Icon(
            Icons.add_a_photo_rounded,
            color: Colors.white.withAlpha(active ? 255 : 210),
            size: 34,
          ),
        ),
      ),
    );
  }
}
