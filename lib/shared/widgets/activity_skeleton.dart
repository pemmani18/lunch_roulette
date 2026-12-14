import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

class ActivitySkeleton extends StatefulWidget {
  const ActivitySkeleton({this.rows = 3, super.key});

  final int rows;

  @override
  State<ActivitySkeleton> createState() => _ActivitySkeletonState();
}

class _ActivitySkeletonState extends State<ActivitySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        widget.rows,
        (index) => AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final offset = (_controller.value * 2) - 1;
            return Container(
              key: ValueKey('activity-skeleton-$index'),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppPalette.surface,
                borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
                gradient: LinearGradient(
                  begin: Alignment(-1.5 + offset, 0),
                  end: Alignment(1.5 + offset, 0),
                  colors: const [
                    AppPalette.surface,
                    AppPalette.surfaceRaised,
                    AppPalette.surface,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: AppPalette.border,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 160,
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppPalette.border,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: index.isEven ? 220 : 170,
                          height: 9,
                          decoration: BoxDecoration(
                            color: AppPalette.surfaceRaised,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
