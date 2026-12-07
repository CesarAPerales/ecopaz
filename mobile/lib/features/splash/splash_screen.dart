import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/gradient_background.dart';
import '../../data/services/ecopaz_api.dart';
import '../auth/auth_gate.dart';

/// Pantalla de bienvenida (mockup 1).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.85, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();

    _start();
  }

  Future<void> _start() async {
    // Muestra el splash un mínimo de tiempo mientras se recupera la sesión.
    await Future.wait<void>([
      Future<void>.delayed(AppConfig.splashDuration),
      EcoPazApi.instance.restoreSession(),
    ]);
    _goHome();
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const AuthGate(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.splashTop,
      body: GradientBackground(
        splash: true,
        child: SafeArea(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  Image.asset(
                    AppAssets.logo,
                    width: 230,
                    filterQuality: FilterQuality.high,
                    semanticLabel: 'Logo de EcoPaz',
                  ),
                  const Spacer(),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Eco',
                          style: AppText.arvo(size: 58, weight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: 'Paz',
                          style: AppText.arvo(
                            size: 58,
                            weight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 2),
                  Text(
                    'Gestión de residuos',
                    style: AppText.arvo(size: 26),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'LA PAZ',
                    style: AppText.arvo(size: 22, spacing: 2),
                  ),
                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
