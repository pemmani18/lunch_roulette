import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

class FoodPhotoPicker extends StatelessWidget {
  const FoodPhotoPicker({
    required this.onPick,
    required this.enabled,
    this.photoName,
    this.preview,
    this.onRemove,
    super.key,
  });

  final VoidCallback onPick;
  final bool enabled;
  final String? photoName;
  final Widget? preview;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoName != null;
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.navy,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border),
      ),
      child: Material(
        color: AppPalette.navy,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPick : null,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: SizedBox(
                      key: ValueKey(photoName ?? 'no-photo'),
                      width: 58,
                      height: 58,
                      child:
                          preview ??
                          Container(
                            color: AppPalette.surfaceRaised,
                            child: Icon(
                              Icons.add_a_photo_outlined,
                              color: AppPalette.cyan.withValues(alpha: 0.9),
                            ),
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        photoName ?? 'Add a food photo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppPalette.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        hasPhoto
                            ? 'Tap to replace'
                            : 'Optional · JPG, PNG or WebP',
                        style: const TextStyle(
                          color: AppPalette.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: hasPhoto ? 'Change photo' : 'Choose photo',
                  onPressed: enabled ? onPick : null,
                  icon: Icon(
                    hasPhoto
                        ? Icons.edit_outlined
                        : Icons.photo_library_outlined,
                  ),
                  color: AppPalette.cyan,
                  visualDensity: VisualDensity.compact,
                ),
                if (onRemove != null)
                  IconButton(
                    tooltip: 'Remove photo',
                    onPressed: enabled ? onRemove : null,
                    icon: const Icon(Icons.close_rounded),
                    color: AppPalette.muted,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
