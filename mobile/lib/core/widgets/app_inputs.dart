import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Estilos compartidos de formularios, botones y avisos.
class AppInputs {
  AppInputs._();

  static OutlineInputBorder _border(Color color, [double width = 2]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static InputDecoration decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: AppText.arvo(size: 15, color: Colors.white70),
      hintStyle: AppText.arvo(size: 15, color: Colors.white38),
      counterStyle: AppText.arvo(size: 12, color: Colors.white54),
      errorStyle: AppText.arvo(size: 12, color: AppColors.error),
      filled: true,
      fillColor: Colors.white.withAlpha(16),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: _border(Colors.white.withAlpha(46), 1.3),
      enabledBorder: _border(Colors.white.withAlpha(46), 1.3),
      focusedBorder: _border(AppColors.accent, 2),
      errorBorder: _border(AppColors.error),
      focusedErrorBorder: _border(AppColors.error, 2.5),
    );
  }
}

/// Botón principal de acción (verde, ancho completo).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bool enabled = !loading && onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            colors: [AppColors.accentDeep, AppColors.accent],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppColors.accent.withAlpha(92),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: enabled ? onPressed : null,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.inkOnAccent,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 22, color: AppColors.inkOnAccent),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.arvo(
                              size: 17,
                              weight: FontWeight.w700,
                              color: AppColors.inkOnAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón secundario con borde blanco.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white70, width: 2),
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        textStyle: AppText.arvo(size: 14),
      ),
    );
  }
}

/// Muestra un aviso breve en la parte inferior.
void showAppSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFF8B1E1E) : AppColors.outline,
        content: Text(message, style: AppText.arvo(size: 14)),
      ),
    );
}

/// Chip de selección con el estilo de la app.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      showCheckmark: false,
      avatar: icon == null
          ? null
          : Icon(
              icon,
              size: 18,
              color: selected ? AppColors.inkOnAccent : Colors.white,
            ),
      label: Text(label),
      labelStyle: AppText.arvo(
        size: 14,
        color: selected ? AppColors.inkOnAccent : Colors.white,
        weight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppColors.accent,
      backgroundColor: Colors.white.withAlpha(20),
      side: BorderSide(
        color: selected ? Colors.transparent : Colors.white.withAlpha(46),
        width: 1.3,
      ),
      shape: const StadiumBorder(),
    );
  }
}
