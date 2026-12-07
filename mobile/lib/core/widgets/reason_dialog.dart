import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_inputs.dart';

/// Pide un motivo (mínimo 5 caracteres). Devuelve el texto o `null` si se cancela.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  String hint = 'Escribe el motivo',
  String confirmLabel = 'Confirmar',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ReasonDialog(title: title, hint: hint, confirmLabel: confirmLabel),
  );
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.hint,
    required this.confirmLabel,
  });

  final String title;
  final String hint;
  final String confirmLabel;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _controller.text.trim();
    if (text.length < 5) {
      setState(() => _error = 'Escribe al menos 5 caracteres.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF063D24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.outline, width: 2.5),
      ),
      title: Text(widget.title, style: AppText.arvo(size: 18, weight: FontWeight.w700)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 300,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        style: AppText.arvo(size: 15),
        decoration: AppInputs.decoration(widget.hint).copyWith(errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancelar', style: AppText.arvo(size: 14)),
        ),
        TextButton(
          onPressed: _confirm,
          child: Text(
            widget.confirmLabel,
            style: AppText.arvo(size: 14, weight: FontWeight.w700, color: AppColors.accent),
          ),
        ),
      ],
    );
  }
}
