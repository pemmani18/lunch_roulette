import 'package:flutter_test/flutter_test.dart';
import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';

void main() {
  test('generates unique six-character alphanumeric invite codes', () {
    final store = MockGroupStore();
    const restaurants = [
      RestaurantOption(name: 'Nori House', dishes: ['Miso ramen']),
      RestaurantOption(name: 'Green Table', dishes: ['Falafel bowl']),
    ];

    final first = store.createGroup(
      name: 'Lunch one',
      restaurants: restaurants,
    );
    final second = store.createGroup(
      name: 'Lunch two',
      restaurants: restaurants,
    );

    expect(first.inviteCode, matches(RegExp(r'^[A-Z0-9]{6}$')));
    expect(second.inviteCode, matches(RegExp(r'^[A-Z0-9]{6}$')));
    expect(second.inviteCode, isNot(first.inviteCode));
  });

  test('replaces a member vote instead of counting duplicate votes', () {
    final store = MockGroupStore();
    final group = store.createGroup(
      name: 'Lunch',
      restaurants: const [
        RestaurantOption(name: 'Nori House', dishes: ['Miso ramen']),
        RestaurantOption(name: 'Green Table', dishes: ['Falafel bowl']),
      ],
    );

    store.recordVote(
      inviteCode: group.inviteCode,
      memberName: 'Sam',
      restaurantName: 'Nori House',
      dishName: 'Miso ramen',
    );
    store.recordVote(
      inviteCode: group.inviteCode,
      memberName: ' sam ',
      restaurantName: 'Green Table',
      dishName: 'Falafel bowl',
    );

    expect(group.totalVotes, 1);
    expect(group.votesForRestaurant('Nori House'), 0);
    expect(group.votesForRestaurant('Green Table'), 1);
  });
}
