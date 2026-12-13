import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';

abstract interface class GroupRepository {
  Future<LunchGroup> createGroup({
    required String name,
    required List<RestaurantOption> restaurants,
  });

  Future<LunchGroup?> findGroup(String inviteCode);

  Future<LunchGroup> recordVote({
    required String inviteCode,
    required String memberName,
    required String restaurantName,
    required String dishName,
  });
}
