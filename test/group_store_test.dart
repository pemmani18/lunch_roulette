import 'package:flutter_test/flutter_test.dart';
import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';

void main() {
  test('generates unique ten-character hexadecimal invite codes', () async {
    final store = MockGroupStore();
    const restaurants = [
      RestaurantOption(name: 'Nori House', dishes: ['Miso ramen']),
      RestaurantOption(name: 'Green Table', dishes: ['Falafel bowl']),
    ];

    final first = await store.createGroup(
      name: 'Lunch one',
      restaurants: restaurants,
    );
    final second = await store.createGroup(
      name: 'Lunch two',
      restaurants: restaurants,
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
        RestaurantOption(name: 'Nori House', dishes: ['Miso ramen']),
        RestaurantOption(name: 'Green Table', dishes: ['Falafel bowl']),
      ],
    );

    await store.recordVote(
      inviteCode: group.inviteCode,
      memberName: 'Sam',
      restaurantName: 'Nori House',
      dishName: 'Miso ramen',
    );
    await store.recordVote(
      inviteCode: group.inviteCode,
      memberName: ' sam ',
      restaurantName: 'Green Table',
      dishName: 'Falafel bowl',
    );

    expect(group.totalVotes, 1);
    expect(group.votesForRestaurant('Nori House'), 0);
    expect(group.votesForRestaurant('Green Table'), 1);
  });

  test('uses aggregate vote counts returned by the backend', () {
    final group = LunchGroup(
      name: 'Shared lunch',
      inviteCode: '3FA92C7D10',
      voteCount: 3,
      restaurants: const [
        RestaurantOption(
          name: 'Nori House',
          dishes: ['Miso ramen', 'Crispy tofu'],
          voteCount: 2,
          dishVoteCounts: {'Miso ramen': 1, 'Crispy tofu': 1},
        ),
        RestaurantOption(
          name: 'Green Table',
          dishes: ['Falafel bowl'],
          voteCount: 1,
          dishVoteCounts: {'Falafel bowl': 1},
        ),
      ],
    );

    expect(group.totalVotes, 3);
    expect(group.leadingRestaurant, 'Nori House');
    expect(group.votesForDish('Nori House', 'Miso ramen'), 1);
    expect(group.leadingDishFor('Nori House'), 'Miso ramen');
  });
}
