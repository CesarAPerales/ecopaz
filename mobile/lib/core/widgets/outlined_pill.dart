import 'package:flutter/material.dart';

/// Tarjeta/botón con borde claro fino, esquinas redondeadas y una sombra suave
/// para dar profundidad. Es la base visual de la interfaz.
class OutlinedPill extends StatelessWidget {
  const OutlinedPill({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.radius = 36,
    this.fill,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: Colors.white.withAlpha(38), width: 1.3),
    );
    return Material(
      color: fill ?? Colors.white.withAlpha(20),
      shape: shape,
      elevation: 3,
      shadowColor: Colors.black.withAlpha(90),
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
