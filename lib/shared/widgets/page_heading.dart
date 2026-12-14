import 'package:material_ui/material_ui.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';

class PageHeading extends StatelessWidget {
  const PageHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.onBack,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (onBack != null) ...[
              IconButton(
                onPressed: onBack,
                tooltip: 'Go back',
                icon: const Icon(Icons.arrow_back_rounded),
                color: AppPalette.text,
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                eyebrow.toUpperCase(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppPalette.cyan,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            color: AppPalette.text,
            fontSize: 32,
            height: 1.08,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppPalette.textSoft,
            fontSize: 16,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
