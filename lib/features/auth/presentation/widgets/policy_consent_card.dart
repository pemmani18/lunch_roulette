import 'package:lunch_roulette/features/auth/domain/legal_policies.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

class PolicyConsentCard extends StatelessWidget {
  const PolicyConsentCard({
    required this.accepted,
    required this.onChanged,
    super.key,
  });

  final bool accepted;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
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
        child: Column(
          children: [
            Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
                splashColor: AppPalette.cyan.withValues(alpha: 0.08),
              ),
              child: ExpansionTile(
                key: const ValueKey('policy-documents-expansion'),
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                title: const Text(
                  'Review policies',
                  style: TextStyle(
                    color: AppPalette.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${LegalPolicies.documents.length} documents · current versions',
                  style: const TextStyle(color: AppPalette.muted, fontSize: 12),
                ),
                leading: const Icon(
                  Icons.policy_outlined,
                  color: AppPalette.cyan,
                ),
                children: [
                  for (final document in LegalPolicies.documents)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: ValueKey('policy-${document.key}'),
                        onPressed: () => _showPolicy(context, document),
                        style: TextButton.styleFrom(
                          foregroundColor: AppPalette.cyan,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.centerLeft,
                        ),
                        icon: const Icon(Icons.description_outlined, size: 17),
                        label: Text('${document.title} · v${document.version}'),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppPalette.border),
            CheckboxListTile(
              key: const ValueKey('policy-consent-checkbox'),
              value: accepted,
              onChanged: onChanged,
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'I agree to all current policy versions',
                style: TextStyle(
                  color: AppPalette.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Required to create your account.',
                style: TextStyle(color: AppPalette.muted, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPolicy(BuildContext context, LegalPolicy document) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppPalette.surface,
      builder: (context) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppPalette.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version ${document.version}',
                  style: const TextStyle(color: AppPalette.muted),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: SingleChildScrollView(
                    child: SelectableText(
                      document.content.trim(),
                      style: const TextStyle(
                        color: AppPalette.textSoft,
                        height: 1.55,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
