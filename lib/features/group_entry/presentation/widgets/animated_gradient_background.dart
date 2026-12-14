import 'dart:math' as math;

import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

class AnimatedGradientBackground extends StatefulWidget {
  const AnimatedGradientBackground({required this.child, super.key});

  final Widget child;

  @override
  State<AnimatedGradientBackground> createState() =>
      _AnimatedGradientBackgroundState();
}

class _AnimatedGradientBackgroundState extends State<AnimatedGradientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _gradientController;

  @override
  void initState() {
    super.initState();
    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _gradientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _gradientController,
      builder: (context, child) {
        final progress = _gradientController.value;
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  key: const ValueKey('animated-gradient-background'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: AppPalette.pageGradient,
                      transform: GradientRotation(progress * math.pi * 2),
                    ),
                  ),
                ),
                IgnorePointer(
                  child: Stack(
                    children: [
                      Positioned(
                        left:
                            width * 0.53 +
                            math.sin(progress * math.pi * 2) * width * 0.08,
                        top: -height * 0.18,
                        child: _AuroraGlow(
                          size: width * 0.72,
                          color: AppPalette.blue.withValues(alpha: 0.15),
                        ),
                      ),
                      Positioned(
                        left:
                            -width * 0.2 +
                            math.cos(progress * math.pi * 2) * width * 0.07,
                        top: height * 0.38,
                        child: _AuroraGlow(
                          size: width * 0.6,
                          color: AppPalette.cyan.withValues(alpha: 0.08),
                        ),
                      ),
                    ],
                  ),
                ),
                ?child,
              ],
            );
          },
        );
      },
      child: widget.child,
    );
  }
}

class _AuroraGlow extends StatelessWidget {
  const _AuroraGlow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}
