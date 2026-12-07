import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const Color _starColor = Color(0xFFFFC857);

/// Estrellas de solo lectura (admite medias estrellas: 4.5).
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.value, this.size = 18});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            value >= i + 1
                ? Icons.star_rounded
                : (value > i + 0.25 ? Icons.star_half_rounded : Icons.star_border_rounded),
            size: size,
            color: value > i ? _starColor : AppColors.navInactive,
          ),
      ],
    );
  }
}

/// Estrellas que el usuario puede tocar para calificar.
class StarPicker extends StatelessWidget {
  const StarPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 42,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: '$i ${i == 1 ? 'estrella' : 'estrellas'}',
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: size + 6, minHeight: size + 6),
            iconSize: size,
            onPressed: () => onChanged(i),
            icon: Icon(
              value >= i ? Icons.star_rounded : Icons.star_border_rounded,
              color: value >= i ? _starColor : AppColors.navInactive,
            ),
          ),
      ],
    );
  }
}
