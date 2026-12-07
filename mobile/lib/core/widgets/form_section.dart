import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Título pequeño + contenido, para ordenar los formularios.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.title,
    required this.child,
    this.errorText,
  });

  final String title;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 10),
            child: Text(
              title,
              style: AppText.arvo(size: 15, weight: FontWeight.w700),
            ),
          ),
          child,
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 8),
              child: Text(
                errorText!,
                style: AppText.arvo(size: 12, color: AppColors.error),
              ),
            ),
        ],
      ),
    );
  }
}
