import 'package:lunch_roulette/features/group_entry/presentation/widgets/animated_gradient_background.dart';
import 'package:material_ui/material_ui.dart';

class AppPageShell extends StatelessWidget {
  const AppPageShell({
    required this.child,
    this.maxWidth = 640,
    this.bottomNavigationBar,
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    final animationDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 420);
    return Scaffold(
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final pagePadding = constraints.maxWidth < 600 ? 20.0 : 32.0;
              return SingleChildScrollView(
                padding: EdgeInsets.all(pagePadding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - (pagePadding * 2))
                        .clamp(0.0, double.infinity)
                        .toDouble(),
                  ),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: animationDuration,
                    curve: Curves.easeOutCubic,
                    builder: (context, progress, content) => Opacity(
                      opacity: progress,
                      child: Transform.translate(
                        offset: Offset(0, 10 * (1 - progress)),
                        child: content,
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: child,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
