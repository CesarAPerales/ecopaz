import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Fondo de la app: degradado "mesh" (varios resplandores) con orbes de luz
/// suaves y un aro fino. Estilo minimalista y elegante, sin símbolos.
/// Con [splash] = true usa los tonos de la pantalla de bienvenida.
class GradientBackground extends StatelessWidget {
  const GradientBackground({
    super.key,
    required this.child,
    this.splash = false,
  });

  final Widget child;
  final bool splash;

  static Widget _glow(Alignment center, double radius, Color color, double edge) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: center,
            radius: radius,
            colors: [color, const Color(0x00000000)],
            stops: [0.0, edge],
          ),
        ),
      ),
    );
  }

  Widget _orb(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, const Color(0x00000000)],
          stops: const [0.0, 1.0],
        ),
      ),
    );
  }

  Widget _ring(double size, Color color, [double width = 1.5]) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: width),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = splash
        ? const [AppColors.splashTop, AppColors.splashMid, AppColors.splashBottom]
        : const [AppColors.greenDeep, AppColors.gradientMid, AppColors.blueDeep];

    return Stack(
      children: [
        // 1. Degradado base diagonal.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: base,
                stops: const [0.0, 0.52, 1.0],
              ),
            ),
          ),
        ),
        // 2. Resplandores "mesh" que dan profundidad y vida.
        _glow(const Alignment(-0.85, -0.95), 1.1, const Color(0x3A2EE59D), 0.5),
        _glow(const Alignment(1.05, -0.6), 0.9, const Color(0x2035D9C4), 0.55),
        _glow(const Alignment(1.05, 1.05), 1.1, const Color(0x2E35D9C4), 0.5),
        _glow(const Alignment(-0.3, 0.95), 1.0, const Color(0x242EE59D), 0.6),
        // 3. Orbes de luz suaves y un aro fino (minimalista, llena sin recargar).
        Positioned(bottom: 110, left: -50, child: _orb(230, const Color(0x1A2EE59D))),
        Positioned(bottom: 320, right: -40, child: _orb(170, const Color(0x1235D9C4))),
        Positioned(bottom: 110, right: 46, child: _ring(72, const Color(0x12FFFFFF))),
        Positioned(top: 160, left: 28, child: _ring(46, const Color(0x10FFFFFF))),
        // 4. Contenido de la pantalla.
        Positioned.fill(child: child),
      ],
    );
  }
}
