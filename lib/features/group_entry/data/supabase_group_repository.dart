import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseGroupRepository implements GroupRepository {
  SupabaseGroupRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<LunchGroup> createGroup({
    required String name,
    required List<RestaurantOption> restaurants,
  }) async {
    final response = await _client.rpc(
      'create_lunch_group',
      params: {
        'p_group_name': name,
        'p_restaurants': restaurants
            .map(
              (restaurant) => {
                'name': restaurant.name,
                'dishes': restaurant.dishes,
              },
            )
            .toList(),
      },
    );
    return _groupFromJson(_asJsonMap(response));
  }

  @override
  Future<LunchGroup?> findGroup(String inviteCode) async {
    final response = await _client.rpc(
      'get_lunch_group',
      params: {'p_invite_code': inviteCode.trim().toUpperCase()},
    );
    if (response == null) return null;

    return _groupFromJson(_asJsonMap(response));
  }

  @override
  Future<LunchGroup> recordVote({
    required String inviteCode,
    required String memberName,
    required String restaurantName,
    required String dishName,
  }) async {
    await _client.rpc(
      'cast_lunch_vote',
      params: {
        'p_invite_code': inviteCode.trim().toUpperCase(),
        'p_member_name': memberName.trim(),
        'p_restaurant_name': restaurantName,
        'p_dish_name': dishName,
      },
    );

    final updatedGroup = await findGroup(inviteCode);
    if (updatedGroup == null) {
      throw StateError('The group no longer exists after recording the vote.');
    }
    return updatedGroup;
  }

  LunchGroup _groupFromJson(Map<String, dynamic> json) {
    final rawRestaurants = json['restaurants'];
    if (rawRestaurants is! List) {
      throw const FormatException('Group response has no restaurant list.');
    }

    final restaurants = rawRestaurants
        .map((item) {
          final restaurant = _asJsonMap(item);
          final rawDishes = restaurant['dishes'];
          if (rawDishes is! List) {
            throw const FormatException(
              'Restaurant response has no dish list.',
            );
          }

          final dishes = <String>[];
          final dishVoteCounts = <String, int>{};
          for (final item in rawDishes) {
            final dish = _asJsonMap(item);
            final name = dish['name'];
            if (name is! String) {
              throw const FormatException('Dish response has no name.');
            }
            dishes.add(name);
            dishVoteCounts[name] = _asInt(dish['vote_count']);
          }

          final name = restaurant['name'];
          if (name is! String) {
            throw const FormatException('Restaurant response has no name.');
          }
          return RestaurantOption(
            name: name,
            dishes: List.unmodifiable(dishes),
            voteCount: _asInt(restaurant['vote_count']),
            dishVoteCounts: Map.unmodifiable(dishVoteCounts),
          );
        })
        .toList(growable: false);

    final name = json['name'];
    final inviteCode = json['invite_code'];
    if (name is! String || inviteCode is! String) {
      throw const FormatException('Group response is missing required fields.');
    }

    return LunchGroup(
      name: name,
      inviteCode: inviteCode,
      restaurants: List.unmodifiable(restaurants),
      voteCount: _asInt(json['vote_count']),
    );
  }

  Map<String, dynamic> _asJsonMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Supabase returned an invalid group response.');
  }

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw const FormatException('Supabase returned an invalid vote count.');
  }
}
