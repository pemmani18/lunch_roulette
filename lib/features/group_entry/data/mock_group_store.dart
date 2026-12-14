import 'dart:math';
import 'dart:typed_data';

import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';

class MockGroupStore implements GroupRepository {
  MockGroupStore({Random? random}) : _random = random ?? Random.secure();

  static const _codeCharacters = '0123456789ABCDEF';

  final Random _random;
  final Map<String, LunchGroup> _groupsByCode = {};
  final List<LunchNotification> _notifications = [];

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
        restaurants.indexed.map(
          (entry) => RestaurantOption(
            id: '$code-${entry.$1}',
            name: entry.$2.name.trim(),
            description: entry.$2.description.trim(),
            imagePath: entry.$2.imagePath,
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
    return updatePoll(
      inviteCode: inviteCode,
      name: group.name,
      restaurants: group.restaurants,
      deadline: deadline,
    );
  }

  @override
  Future<LunchGroup> updatePoll({
    required String inviteCode,
    required String name,
    required List<RestaurantOption> restaurants,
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
    if (!group.isCreator) {
      throw StateError('Only the creator can update this poll.');
    }
    if (name.trim().isEmpty || name.trim().length > 80) {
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
    final names = restaurants
        .map((restaurant) => restaurant.name.trim().toLowerCase())
        .toSet();
    if (names.length != restaurants.length ||
        restaurants.any(
          (restaurant) =>
              restaurant.name.trim().isEmpty ||
              restaurant.name.trim().length > 80 ||
              restaurant.description.trim().isEmpty ||
              restaurant.description.trim().length > 240,
        )) {
      throw ArgumentError.value(
        restaurants,
        'restaurants',
        'Add distinct restaurant names and descriptions within the limits.',
      );
    }

    group.updateDetails(
      name: name.trim(),
      restaurants: restaurants.indexed
          .map(
            (entry) => RestaurantOption(
              id: entry.$2.id ?? '${group.inviteCode}-${entry.$1}',
              name: entry.$2.name.trim(),
              description: entry.$2.description.trim(),
              imagePath: entry.$2.imagePath,
            ),
          )
          .toList(growable: false),
      deadline: deadline,
    );
    _notifyParticipants(group);
    return group;
  }

  @override
  Future<void> deletePoll({required String inviteCode}) async {
    final normalizedCode = inviteCode.trim().toUpperCase();
    final group = _groupsByCode[normalizedCode];
    if (group == null) {
      throw ArgumentError.value(
        inviteCode,
        'inviteCode',
        'No group exists for this invite code.',
      );
    }
    _groupsByCode.remove(normalizedCode);
    _notifications.removeWhere(
      (notification) => notification.inviteCode == normalizedCode,
    );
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

    final previousVoteId = group.voteIdForMember(trimmedMemberName);
    final selectedRestaurant = restaurant;
    group.recordVote(
      LunchVote(
        voteId: previousVoteId ?? _newVoteId(),
        restaurantId: selectedRestaurant.id,
        memberName: trimmedMemberName,
        restaurantName: restaurantName,
      ),
    );
    return group;
  }

  @override
  Future<List<LunchGroup>> participatedPolls() async => _groupsByCode.values
      .where((group) => group.hasParticipants)
      .toList(growable: false);

  @override
  Future<List<LunchNotification>> notifications() async =>
      List.unmodifiable(_notifications.reversed);

  @override
  Future<void> markNotificationRead(String id) async {
    final index = _notifications.indexWhere(
      (notification) => notification.id == id,
    );
    if (index < 0) return;
    final current = _notifications[index];
    _notifications[index] = LunchNotification(
      id: current.id,
      groupId: current.groupId,
      inviteCode: current.inviteCode,
      title: current.title,
      body: current.body,
      createdAt: current.createdAt,
      type: current.type,
      readAt: DateTime.now(),
    );
  }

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

  String _newVoteId() => List.generate(
    32,
    (_) => _codeCharacters[_random.nextInt(_codeCharacters.length)],
  ).join();

  void _notifyParticipants(LunchGroup group) {
    _notifications.removeWhere(
      (existing) =>
          existing.inviteCode == group.inviteCode &&
          existing.type == 'poll_updated',
    );
    for (final participant in group.participantKeys) {
      _notifications.add(
        LunchNotification(
          id: '${group.inviteCode}-$participant-${DateTime.now().microsecondsSinceEpoch}',
          groupId: group.id ?? group.inviteCode,
          inviteCode: group.inviteCode,
          title: 'Lunch poll updated',
          body:
              'The poll "${group.name}" changed. Review the options and cast or update your vote.',
          createdAt: DateTime.now(),
          type: 'poll_updated',
        ),
      );
    }
  }
}
