import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'outlined_pill.dart';

/// Tarjeta de acción moderna: chip de ícono + título + subtítulo + chevron.
/// Es el bloque base de los menús de inicio (vecino, operador, administrador).
class AppActionCard extends StatelessWidget {
  const AppActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.tint,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// Widget opcional a la derecha (p. ej. un contador). Si es nulo, muestra el chevron.
  final Widget? trailing;

  /// Color de acento del chip (por defecto el verde de la marca).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final Color c = tint ?? AppColors.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: OutlinedPill(
        onTap: onTap,
        radius: 24,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c.withAlpha(30),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Icon(icon, color: c, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.arvo(size: 17, weight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: AppText.arvo(size: 13, color: AppColors.navInactive)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing ?? const Icon(Icons.chevron_right_rounded, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}

/// Encabezado de pantallas internas (las que se abren con "atrás"):
/// botón de retroceso + título + acción opcional a la derecha.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _CircleIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.arvo(size: 20, weight: FontWeight.w800),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.arvo(size: 12.5, color: AppColors.navInactive),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withAlpha(18),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

/// Mosaico de estadística: número grande + etiqueta, con ícono opcional.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.tint,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final Color c = tint ?? AppColors.accent;
    return OutlinedPill(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: c, size: 24),
            const SizedBox(height: 10),
          ],
          Text(value, style: AppText.arvo(size: 26, weight: FontWeight.w800, color: c)),
          const SizedBox(height: 2),
          Text(label, style: AppText.arvo(size: 12.5, color: AppColors.navInactive)),
        ],
      ),
    );
  }
}

/// Estado vacío elegante: ícono de línea + mensaje centrado.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message, this.hint});

  final IconData icon;
  final String message;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 38, color: AppColors.navInactive),
            ),
            const SizedBox(height: 18),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.arvo(size: 16, weight: FontWeight.w700),
            ),
            if (hint != null) ...[
              const SizedBox(height: 6),
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: AppText.arvo(size: 13, color: AppColors.navInactive),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
