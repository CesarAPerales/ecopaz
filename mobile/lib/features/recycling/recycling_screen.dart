import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/recycling_progress.dart';
import '../../data/services/ecopaz_api.dart';

/// Proceso de reciclaje (mockup 5): logo con residuos flotando y barra de avance.
class RecyclingScreen extends StatefulWidget {
  const RecyclingScreen({super.key, required this.active});

  final bool active;

  @override
  State<RecyclingScreen> createState() => _RecyclingScreenState();
}

class _RecyclingScreenState extends State<RecyclingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;
  RecyclingProgress? _progress;
  String? _error;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
    _load();
  }

  @override
  void didUpdateWidget(covariant RecyclingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) _load();
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final progress = await EcoPazApi.instance.progress();
      if (!mounted) return;
      setState(() {
        _progress = progress;
        _error = null;
      });
    } on Object catch (e) {
      if (!mounted) return;
      if (_progress == null) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ScreenHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              children: [
                SizedBox(
                  height: 340,
                  child: Stack(
                    children: [
                      Center(
                        child: Image.asset(
                          AppAssets.logo,
                          width: 200,
                          filterQuality: FilterQuality.high,
                          semanticLabel: 'Símbolo de reciclaje',
                        ),
                      ),
                      Positioned(
                        left: 0,
                        top: 4,
                        child: _Floating(
                          animation: _float,
                          phase: 0,
                          child: Image.asset(AppAssets.wasteBottle, width: 100),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 0,
                        child: _Floating(
                          animation: _float,
                          phase: 0.25,
                          child: Image.asset(AppAssets.wastePaper, width: 62),
                        ),
                      ),
                      Positioned(
                        left: 6,
                        bottom: 0,
                        child: _Floating(
                          animation: _float,
                          phase: 0.5,
                          child: Image.asset(AppAssets.wasteGlass, width: 56),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 12,
                        child: _Floating(
                          animation: _float,
                          phase: 0.75,
                          child: Image.asset(AppAssets.wasteCan, width: 66),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _progressSection(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _progressSection() {
    final progress = _progress;
    if (progress == null) {
      if (_error != null) {
        return ErrorView(
          message: _error!,
          onRetry: () {
            setState(() => _error = null);
            _load();
          },
        );
      }
      return const Padding(
        padding: EdgeInsets.all(24),
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return Column(
      children: [
        Text(
          'Proceso de reciclaje al ${progress.percent}%',
          style: AppText.arvo(size: 15, weight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: 'Avance de reciclaje ${progress.percent} por ciento',
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.outline, width: 3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(color: Colors.black.withAlpha(25)),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progress.percent / 100),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: value.clamp(0.0, 1.0),
                        heightFactor: 1,
                        child: const ColoredBox(color: AppColors.progressGreen),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${progress.recycledKg.round()} kg de ${progress.goalKg.round()} kg de la meta',
          style: AppText.arvo(size: 12, color: AppColors.navInactive),
        ),
      ],
    );
  }
}

/// Mueve suavemente a su hijo hacia arriba y abajo.
class _Floating extends StatelessWidget {
  const _Floating({
    required this.animation,
    required this.phase,
    required this.child,
  });

  final Animation<double> animation;
  final double phase;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = (animation.value + phase) * 2 * math.pi;
        return Transform.translate(
          offset: Offset(0, math.sin(t) * 7),
          child: Transform.rotate(angle: math.sin(t) * 0.05, child: child),
        );
      },
    );
  }
}
