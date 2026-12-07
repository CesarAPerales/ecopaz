import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Marca "EcoPaz" (símbolo + nombre) que aparece arriba en todas las pantallas.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.width = 215, this.subtitleSize = 20});

  final double width;
  final double subtitleSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AppAssets.logo,
          width: 42,
          height: 42,
          filterQuality: FilterQuality.high,
          semanticLabel: 'EcoPaz',
        ),
        const SizedBox(width: 11),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Eco', style: AppText.arvo(size: 27, weight: FontWeight.w700)),
              TextSpan(
                text: 'Paz',
                style: AppText.arvo(size: 27, weight: FontWeight.w700, color: AppColors.accent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
