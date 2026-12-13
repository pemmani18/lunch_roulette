import 'dart:math' as math;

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
      duration: const Duration(seconds: 60),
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
        return Container(
          key: const ValueKey('animated-gradient-background'),
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: const [
                Color(0xFF0A1744),
                Color(0xFF173FA6),
                Color(0xFF3B6FE8),
              ],
              transform: GradientRotation(progress * math.pi * 2),
            ),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
