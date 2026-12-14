import 'package:flutter_test/flutter_test.dart';
import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';

void main() {
  DateTime futureDeadline() => DateTime.now().add(const Duration(hours: 1));

  test('generates unique ten-character hexadecimal invite codes', () async {
    final store = MockGroupStore();
    const restaurants = [
      RestaurantOption(
        name: 'Nori House',
        description: 'Comforting ramen with fresh noodles.',
      ),
      RestaurantOption(
        name: 'Green Table',
        description: 'Bright bowls with local vegetables.',
      ),
    ];

    final first = await store.createGroup(
      name: 'Lunch one',
      restaurants: restaurants,
      deadline: futureDeadline(),
    );
    final second = await store.createGroup(
      name: 'Lunch two',
      restaurants: restaurants,
      deadline: futureDeadline(),
    );

    expect(first.inviteCode, matches(RegExp(r'^[A-F0-9]{10}$')));
    expect(second.inviteCode, matches(RegExp(r'^[A-F0-9]{10}$')));
    expect(second.inviteCode, isNot(first.inviteCode));
  });

  test('replaces a member vote instead of counting duplicate votes', () async {
    final store = MockGroupStore();
    final group = await store.createGroup(
      name: 'Lunch',
      restaurants: const [
        RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
        RestaurantOption(name: 'Green Table', description: 'Seasonal bowls.'),
      ],
      deadline: futureDeadline(),
    );

    await store.recordVote(
      inviteCode: group.inviteCode,
      memberName: 'Sam',
      restaurantName: 'Nori House',
    );
    await store.recordVote(
      inviteCode: group.inviteCode,
      memberName: ' sam ',
      restaurantName: 'Green Table',
    );

    expect(group.totalVotes, 1);
    expect(group.votesForRestaurant('Nori House'), 0);
    expect(group.votesForRestaurant('Green Table'), 1);
    expect(group.myVote?.restaurantName, 'Green Table');
  });

  test(
    'updates an open poll deadline and keeps participated history',
    () async {
      final store = MockGroupStore();
      final initialDeadline = futureDeadline();
      final group = await store.createGroup(
        name: 'Lunch',
        restaurants: const [
          RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
          RestaurantOption(name: 'Green Table', description: 'Seasonal bowls.'),
        ],
        deadline: initialDeadline,
      );
      await store.recordVote(
        inviteCode: group.inviteCode,
        memberName: 'Sam',
        restaurantName: 'Nori House',
      );

      final newDeadline = DateTime.now().add(const Duration(hours: 2));
      final updated = await store.updateDeadline(
        inviteCode: group.inviteCode,
        deadline: newDeadline,
      );

      expect(updated.deadline, newDeadline);
      expect(await store.participatedPolls(), contains(group));
    },
  );

  test(
    'poll edits notify participants and keep vote identity on recast',
    () async {
      final store = MockGroupStore();
      final group = await store.createGroup(
        name: 'Lunch',
        restaurants: const [
          RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
          RestaurantOption(name: 'Green Table', description: 'Seasonal bowls.'),
          RestaurantOption(name: 'Taco Club', description: 'Street tacos.'),
        ],
        deadline: futureDeadline(),
      );
      await store.joinGroup(inviteCode: group.inviteCode, memberName: 'Sam');
      await store.recordVote(
        inviteCode: group.inviteCode,
        memberName: 'Sam',
        restaurantName: 'Nori House',
      );
      final originalVoteId = group.myVote!.voteId;

      final updated = await store.updatePoll(
        inviteCode: group.inviteCode,
        name: 'Friday lunch',
        restaurants: [group.restaurants[1], group.restaurants[2]],
        deadline: DateTime.now().add(const Duration(hours: 2)),
      );

      expect(updated.name, 'Friday lunch');
      expect(updated.myVote, isNull);
      expect(updated.voteIdForMember('Sam'), originalVoteId);
      final notifications = await store.notifications();
      expect(notifications, hasLength(2));
      expect(
        notifications.every(
          (notification) => notification.type == 'poll_updated',
        ),
        isTrue,
      );

      await store.recordVote(
        inviteCode: group.inviteCode,
        memberName: 'Sam',
        restaurantName: 'Green Table',
      );
      expect(group.myVote!.voteId, originalVoteId);
    },
  );

  test('deleting a poll removes it and its local notifications', () async {
    final store = MockGroupStore();
    final group = await store.createGroup(
      name: 'Lunch',
      restaurants: const [
        RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
        RestaurantOption(name: 'Green Table', description: 'Seasonal bowls.'),
      ],
      deadline: futureDeadline(),
    );
    await store.updatePoll(
      inviteCode: group.inviteCode,
      name: 'Updated lunch',
      restaurants: group.restaurants,
      deadline: futureDeadline(),
    );

    await store.deletePoll(inviteCode: group.inviteCode);

    expect(await store.findGroup(group.inviteCode), isNull);
    expect(await store.notifications(), isEmpty);
  });

  test('closes voting at the deadline', () async {
    final store = MockGroupStore();
    final group = await store.createGroup(
      name: 'Soon to close',
      restaurants: const [
        RestaurantOption(name: 'Nori House', description: 'Fresh ramen.'),
        RestaurantOption(name: 'Green Table', description: 'Seasonal bowls.'),
      ],
      deadline: DateTime.now().add(const Duration(milliseconds: 50)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 70));

    expect(group.isClosed, isTrue);
    await expectLater(
      store.recordVote(
        inviteCode: group.inviteCode,
        memberName: 'Sam',
        restaurantName: 'Nori House',
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('uses aggregate vote counts returned by the backend model', () {
    final group = LunchGroup(
      name: 'Shared lunch',
      inviteCode: '3FA92C7D10',
      deadline: DateTime.now().add(const Duration(hours: 1)),
      voteCount: 3,
      restaurants: const [
        RestaurantOption(
          name: 'Nori House',
          description: 'Fresh ramen.',
          voteCount: 2,
        ),
        RestaurantOption(
          name: 'Green Table',
          description: 'Seasonal bowls.',
          voteCount: 1,
        ),
      ],
    );

    expect(group.totalVotes, 3);
    expect(group.leadingRestaurant, 'Nori House');
    expect(group.isClosed, isFalse);
  });
}
