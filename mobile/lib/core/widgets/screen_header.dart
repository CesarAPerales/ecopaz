import 'package:flutter/material.dart';

import 'brand_header.dart';

/// Encabezado de las pantallas principales (logotipo + acción opcional).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const BrandHeader(),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
