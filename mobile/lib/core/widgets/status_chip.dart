import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/status_style.dart';
import '../utils/formatters.dart';

/// Etiqueta de color con el estado de un reporte o recolección.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        statusLabel(status),
        style: AppText.arvo(size: 11, weight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}
