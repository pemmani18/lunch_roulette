import 'package:lunch_roulette/features/auth/domain/legal_policies.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class PolicyLibraryPage extends StatelessWidget {
  const PolicyLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'LUNCH ROULETTE',
            title: 'Policies & agreements.',
            subtitle: 'Review the current policies any time. Your acceptance is tracked by document and version.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 22),
          ...LegalPolicies.documents.map(
            (document) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppPalette.surface,
                borderRadius: BorderRadius.circular(AppPalette.radius),
                border: Border.all(color: AppPalette.border),
              ),
              child: ExpansionTile(
                key: ValueKey('policy-library-${document.key}'),
                title: Text(
                  document.title,
                  style: const TextStyle(
                    color: AppPalette.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Version ${document.version} · ${document.summary}',
                  style: const TextStyle(color: AppPalette.muted),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                children: [
                  SelectableText(
                    document.content.trim(),
                    style: const TextStyle(
                      color: AppPalette.textSoft,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Lunch Roulette is currently free and does not offer subscriptions or paid features. These in-app policies are product information and are not a substitute for legal advice.',
            style: TextStyle(color: AppPalette.textSoft, height: 1.5),
          ),
        ],
      ),
    );
  }
}
