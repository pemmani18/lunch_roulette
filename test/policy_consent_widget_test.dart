import 'package:flutter_test/flutter_test.dart';
import 'package:lunch_roulette/features/auth/domain/legal_policies.dart';
import 'package:lunch_roulette/features/auth/presentation/widgets/policy_consent_card.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('policy consent is unchecked until the user accepts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PolicyConsentCard(accepted: false, onChanged: (_) {}),
          ),
        ),
      ),
    );

    final checkbox = tester.widget<CheckboxListTile>(
      find.byKey(const ValueKey('policy-consent-checkbox')),
    );
    expect(checkbox.value, isFalse);
    expect(
      find.byKey(const ValueKey('policy-documents-expansion')),
      findsOneWidget,
    );
    for (final policy in LegalPolicies.documents) {
      expect(find.byKey(ValueKey('policy-${policy.key}')), findsNothing);
    }

    await tester.tap(find.byKey(const ValueKey('policy-documents-expansion')));
    await tester.pumpAndSettle();
    for (final policy in LegalPolicies.documents) {
      expect(find.byKey(ValueKey('policy-${policy.key}')), findsOneWidget);
    }
  });
}
