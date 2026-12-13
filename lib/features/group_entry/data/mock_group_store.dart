import 'dart:math';
import 'dart:typed_data';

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
    required DateTime deadline,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 80) {
      throw ArgumentError.value(
        name,
        'name',
        'Group name must be 1 to 80 characters.',
      );
    }
    if (restaurants.length < 2 || restaurants.length > 20) {
      throw ArgumentError.value(
        restaurants,
        'restaurants',
        'Add between 2 and 20 restaurants.',
      );
    }
    if (!deadline.isAfter(DateTime.now())) {
      throw ArgumentError.value(
        deadline,
        'deadline',
        'Poll deadline must be in the future.',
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
          restaurant.description.trim().isEmpty,
    )) {
      throw ArgumentError.value(
        restaurants,
        'restaurants',
        'Each restaurant needs a name and a description.',
      );
    }
    if (restaurants.any(
      (restaurant) =>
          restaurant.name.trim().length > 80 ||
          restaurant.description.trim().length > 240,
    )) {
      throw ArgumentError.value(
        restaurants,
        'restaurants',
        'Restaurant names must be at most 80 characters and descriptions at most 240.',
      );
    }

    final code = _generateUniqueCode();
    final group = LunchGroup(
      name: trimmedName,
      inviteCode: code,
      deadline: deadline,
      isCreator: true,
      restaurants: List.unmodifiable(
        restaurants.map(
          (restaurant) => RestaurantOption(
            name: restaurant.name.trim(),
            description: restaurant.description.trim(),
            imagePath: restaurant.imagePath,
          ),
        ),
      ),
    );
    group.join('Host');
    _groupsByCode[code] = group;
    return group;
  }

  @override
  Future<LunchGroup?> findGroup(String inviteCode) async =>
      _groupsByCode[inviteCode.trim().toUpperCase()];

  @override
  Future<LunchGroup?> joinGroup({
    required String inviteCode,
    required String memberName,
  }) async {
    final group = await findGroup(inviteCode);
    if (group == null) return null;
    group.join(memberName);
    return group;
  }

  @override
  Future<LunchGroup> updateDeadline({
    required String inviteCode,
    required DateTime deadline,
  }) async {
    final group = await findGroup(inviteCode);
    if (group == null) {
      throw ArgumentError.value(
        inviteCode,
        'inviteCode',
        'No group exists for this invite code.',
      );
    }
    if (group.isClosed || !deadline.isAfter(DateTime.now())) {
      throw StateError('Only open polls can have a future deadline.');
    }
    group.deadline = deadline;
    return group;
  }

  @override
  Future<LunchGroup> recordVote({
    required String inviteCode,
    required String memberName,
    required String restaurantName,
  }) async {
    final group = await findGroup(inviteCode);
    if (group == null) {
      throw ArgumentError.value(
        inviteCode,
        'inviteCode',
        'No group exists for this invite code.',
      );
    }
    if (group.isClosed) throw StateError('This poll has closed.');

    final restaurant = group.restaurants
        .where((item) => item.name == restaurantName)
        .firstOrNull;
    if (restaurant == null) {
      throw ArgumentError('The selected restaurant is not in this group.');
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
      LunchVote(memberName: trimmedMemberName, restaurantName: restaurantName),
    );
    return group;
  }

  @override
  Future<List<LunchGroup>> participatedPolls() async => _groupsByCode.values
      .where((group) => group.hasParticipants)
      .toList(growable: false);

  @override
  Future<List<LunchNotification>> notifications() async => const [];

  @override
  Future<void> markNotificationRead(String id) async {}

  @override
  Future<String> uploadRestaurantImage({
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async => 'mock/$fileName';

  @override
  Future<void> deleteRestaurantImage(String imagePath) async {}

  @override
  String? restaurantImageUrl(String? imagePath) => null;

  @override
  Future<void> registerPushToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> removePushToken(String token) async {}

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
