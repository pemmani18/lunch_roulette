import 'dart:math';

import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';

class MockGroupStore implements GroupRepository {
  MockGroupStore({Random? random}) : _random = random ?? Random.secure();

  static const _codeCharacters = '0123456789ABCDEF';

  final Random _random;
  final Map<String, LunchGroup> _groupsByCode = {};

  @override
  Future<LunchGroup> createGroup({
    required String name,
    required List<RestaurantOption> restaurants,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Group name cannot be empty.');
    }
    if (restaurants.length < 2) {
      throw ArgumentError.value(
        restaurants,
        'restaurants',
        'Add at least two restaurants.',
      );
    }
    final restaurantNames = restaurants
        .map((restaurant) => restaurant.name.trim().toLowerCase())
        .toSet();
    if (restaurantNames.length != restaurants.length) {
      throw ArgumentError.value(
        restaurants,
        'restaurants',
        'Restaurant names must be unique.',
      );
    }
    if (restaurants.any(
      (restaurant) =>
          restaurant.name.trim().isEmpty ||
          restaurant.dishes.isEmpty ||
          restaurant.dishes.any((dish) => dish.trim().isEmpty),
    )) {
      throw ArgumentError.value(
        restaurants,
        'restaurants',
        'Each restaurant needs a name and at least one dish.',
      );
    }

    final code = _generateUniqueCode();
    final group = LunchGroup(
      name: trimmedName,
      inviteCode: code,
      restaurants: List.unmodifiable(
        restaurants.map(
          (restaurant) => RestaurantOption(
            name: restaurant.name.trim(),
            dishes: List.unmodifiable(
              restaurant.dishes.map((dish) => dish.trim()),
            ),
          ),
        ),
      ),
    );
    _groupsByCode[code] = group;
    return group;
  }

  @override
  Future<LunchGroup?> findGroup(String inviteCode) async =>
      _groupsByCode[inviteCode.trim().toUpperCase()];

  @override
  Future<LunchGroup> recordVote({
    required String inviteCode,
    required String memberName,
    required String restaurantName,
    required String dishName,
  }) async {
    final group = await findGroup(inviteCode);
    if (group == null) {
      throw ArgumentError.value(
        inviteCode,
        'inviteCode',
        'No group exists for this invite code.',
      );
    }

    final restaurant = group.restaurants
        .where((item) => item.name == restaurantName)
        .firstOrNull;
    if (restaurant == null || !restaurant.dishes.contains(dishName)) {
      throw ArgumentError(
        'The selected restaurant or dish is not in this group.',
      );
    }

    final trimmedMemberName = memberName.trim();
    if (trimmedMemberName.isEmpty) {
      throw ArgumentError.value(
        memberName,
        'memberName',
        'Member name cannot be empty.',
      );
    }

    group.recordVote(
      LunchVote(
        memberName: trimmedMemberName,
        restaurantName: restaurantName,
        dishName: dishName,
      ),
    );
    return group;
  }

  String _generateUniqueCode() {
    late String code;
    do {
      code = List.generate(
        10,
        (_) => _codeCharacters[_random.nextInt(_codeCharacters.length)],
      ).join();
    } while (_groupsByCode.containsKey(code));
    return code;
  }
}
