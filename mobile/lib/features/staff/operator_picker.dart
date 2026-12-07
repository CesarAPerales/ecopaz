import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_inputs.dart';
import '../../data/models/auth_user.dart';
import '../../data/services/ecopaz_api.dart';

/// Diálogo para que el administrador elija a qué operador asignar una tarea.
/// [excludeUserId] evita ofrecer a quien creó el reporte.
Future<AuthUser?> pickOperator(BuildContext context, {String? excludeUserId}) async {
  var operators = <AuthUser>[];
  try {
    final all = await EcoPazApi.instance.adminUsers();
    operators = all
        .where((u) => u.role == 'operador' && u.active && u.id != excludeUserId)
        .toList();
  } on Object catch (e) {
    if (context.mounted) showAppSnack(context, e.toString(), error: true);
    return null;
  }
  if (!context.mounted) return null;
  if (operators.isEmpty) {
    showAppSnack(context, 'No hay operadores activos disponibles.', error: true);
    return null;
  }
  return showDialog<AuthUser>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      backgroundColor: const Color(0xFF063D24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.outline, width: 2.5),
      ),
      title: Text('Asignar a...', style: AppText.arvo(size: 18, weight: FontWeight.w700)),
      children: [
        for (final op in operators)
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(op),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(op.name, style: AppText.arvo(size: 15, weight: FontWeight.w700)),
                Text(
                  op.zones.isEmpty ? 'Sin zonas asignadas' : op.zones.join(', '),
                  style: AppText.arvo(size: 12, color: AppColors.navInactive),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
