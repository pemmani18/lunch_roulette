import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lunch_roulette/app.dart';
import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/notification_center_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/user_route_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  tearDown(() {
    TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher
        .clearAllTestValues();
  });

  testWidgets('gradient loops without an abrupt seam', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);

    await tester.pumpWidget(MyApp(store: MockGroupStore()));
    await tester.pump(const Duration(milliseconds: 9900));
    final beforeLoop = _gradientRotation(tester).radians;
    await tester.pump(const Duration(milliseconds: 100));
    final afterLoop = _gradientRotation(tester).radians;
    final directDifference = (afterLoop - beforeLoop).abs();
    final circularDifference = math.min(
      directDifference,
      (2 * math.pi) - directDifference,
    );

    expect(circularDifference, lessThan(0.2));
  });

  testWidgets('stacks home actions on a phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);

    await tester.pumpWidget(MyApp(store: MockGroupStore()));

    final layout = tester.widget<Flex>(
      find.byKey(const ValueKey('choice-layout')),
    );
    expect(layout.direction, Axis.vertical);
    expect(find.text('Where should\nyour crew eat?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('places home actions side by side on a wide screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 900);

    await tester.pumpWidget(MyApp(store: MockGroupStore()));

    final layout = tester.widget<Flex>(
      find.byKey(const ValueKey('choice-layout')),
    );
    expect(layout.direction, Axis.horizontal);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses bottom tabs and shows notifications only on Home', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final store = MockGroupStore();
    await store.createGroup(
      name: 'Created lunch',
      restaurants: const [
        RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
        RestaurantOption(name: 'Green Table', description: 'Seasonal bowls.'),
      ],
      deadline: DateTime.now().add(const Duration(hours: 1)),
    );

    await tester.pumpWidget(MyApp(store: store));

    expect(find.byKey(const ValueKey('home-notifications')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-home')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-my-polls')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-profile')), findsOneWidget);
    expect(find.byTooltip('Account and polls'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nav-my-polls')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Created lunch'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-notifications')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pump();
    expect(
      find.text('Profile settings are available when signed in.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('home-notifications')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nav-home')));
    await tester.pump();
    expect(find.byKey(const ValueKey('home-notifications')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps sign out in Profile and collapses password changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final client = SupabaseClient(
      'http://localhost:54321',
      'test-anon-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    var didSignOut = false;

    await tester.pumpWidget(
      MaterialApp(
        home: UserRoutePage(
          store: MockGroupStore(),
          client: client,
          onSignOut: () async {
            didSignOut = true;
          },
        ),
      ),
    );

    expect(find.byKey(const ValueKey('profile-sign-out')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('nav-profile')));
    await tester.pump();
    expect(find.byKey(const ValueKey('profile-sign-out')), findsOneWidget);
    expect(find.byKey(const ValueKey('current-password')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('password-section')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('current-password')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('profile-sign-out')));
    await tester.tap(find.byKey(const ValueKey('profile-sign-out')));
    await tester.pump();
    expect(didSignOut, isTrue);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('admin creates restaurant-only options and can change a vote', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    final store = MockGroupStore();

    await tester.pumpWidget(MyApp(store: store));
    await tester.ensureVisible(
      find.byKey(const ValueKey('create-group-action')),
    );
    await tester.tap(find.byKey(const ValueKey('create-group-action')));
    await pumpRoute(tester);

    await _enterText(tester, 'group-name-field', 'Friday lunch');
    await _enterText(tester, 'restaurant-name-0', 'Nori House');
    await _enterText(
      tester,
      'restaurant-description-0',
      'Fresh noodles and a cozy room.',
    );
    await _enterText(tester, 'restaurant-name-1', 'Green Table');
    await _enterText(
      tester,
      'restaurant-description-1',
      'Bright bowls with local vegetables.',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('create-group-submit')),
    );
    await tester.pump();
    await tester.dragFrom(const Offset(190, 700), const Offset(0, -300));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('create-group-submit')));
    await pumpRoute(tester);
    expect(tester.takeException(), isNull);

    final group = await store.findGroup(
      tester.widget<Text>(find.byKey(const ValueKey('invite-code'))).data!,
    );
    expect(group, isNotNull);
    expect(group!.inviteCode, matches(RegExp(r'^[A-F0-9]{10}$')));

    await tester.ensureVisible(find.byKey(const ValueKey('vote-as-host')));
    await tester.tap(find.byKey(const ValueKey('vote-as-host')));
    await pumpRoute(tester);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(
      find.byKey(const ValueKey('restaurant-choice-0')),
    );
    await tester.tap(find.byKey(const ValueKey('restaurant-choice-0')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('vote-submit')));
    await pumpRoute(tester);

    final winner = tester.widget<Text>(
      find.byKey(const ValueKey('leading-restaurant')),
    );
    expect(winner.data, 'Nori House');
    expect(group.totalVotes, 1);
    expect(
      group.restaurants.first.description,
      'Fresh noodles and a cozy room.',
    );

    await tester.ensureVisible(find.byKey(const ValueKey('change-vote')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('change-vote')));
    await pumpRoute(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('restaurant-choice-1')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('restaurant-choice-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('vote-submit')));
    await pumpRoute(tester);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('leading-restaurant')))
          .data,
      'Green Table',
    );
    expect(group.totalVotes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('member can join with a code and update the group tally', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1000);
    final store = MockGroupStore();
    final group = await store.createGroup(
      name: 'Team lunch',
      restaurants: const [
        RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
        RestaurantOption(name: 'Green Table', description: 'Falafel bowls.'),
      ],
      deadline: DateTime.now().add(const Duration(hours: 1)),
    );

    await tester.pumpWidget(MyApp(store: store));
    await tester.ensureVisible(find.byKey(const ValueKey('join-group-action')));
    await tester.tap(find.byKey(const ValueKey('join-group-action')));
    await pumpRoute(tester);
    await tester.enterText(
      find.byKey(const ValueKey('join-code-field')),
      group.inviteCode.toLowerCase(),
    );
    await tester.enterText(
      find.byKey(const ValueKey('member-name-field')),
      'Sam',
    );
    await tester.tap(find.byKey(const ValueKey('join-submit')));
    await pumpRoute(tester);

    await tester.tap(find.byKey(const ValueKey('restaurant-choice-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('vote-submit')));
    await pumpRoute(tester);

    final winner = tester.widget<Text>(
      find.byKey(const ValueKey('leading-restaurant')),
    );
    expect(winner.data, 'Green Table');
    expect(group.totalVotes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('poll update notification opens the ballot to recast', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1000);
    final store = MockGroupStore();
    final group = await store.createGroup(
      name: 'Team lunch',
      restaurants: const [
        RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
        RestaurantOption(name: 'Green Table', description: 'Seasonal bowls.'),
      ],
      deadline: DateTime.now().add(const Duration(hours: 1)),
    );
    await store.joinGroup(inviteCode: group.inviteCode, memberName: 'Sam');
    await store.recordVote(
      inviteCode: group.inviteCode,
      memberName: 'Sam',
      restaurantName: 'Nori House',
    );
    final voteId = group.myVote!.voteId;
    await store.updatePoll(
      inviteCode: group.inviteCode,
      name: 'Updated team lunch',
      restaurants: group.restaurants,
      deadline: DateTime.now().add(const Duration(hours: 2)),
    );
    final notification = (await store.notifications()).first;

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationCenterPage(store: store, memberName: 'Sam'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final notificationTile = find.byKey(
      ValueKey('notification-${notification.id}'),
    );
    await tester.ensureVisible(notificationTile);
    await tester.tap(notificationTile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const ValueKey('vote-submit')), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('restaurant-choice-1')),
    );
    await tester.tap(find.byKey(const ValueKey('restaurant-choice-1')));
    await tester.tap(find.byKey(const ValueKey('vote-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(group.myVote?.restaurantName, 'Green Table');
    expect(group.myVote?.voteId, voteId);
    expect(tester.takeException(), isNull);
  });
}

Future<void> pumpRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _enterText(WidgetTester tester, String key, String text) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
}

GradientRotation _gradientRotation(WidgetTester tester) {
  final background = tester.widget<Container>(
    find.byKey(const ValueKey('animated-gradient-background')),
  );
  final gradient =
      (background.decoration! as BoxDecoration).gradient! as LinearGradient;
  return gradient.transform! as GradientRotation;
}
