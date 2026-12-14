import 'dart:typed_data';

import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';

class PollImageCleanupException implements Exception {
  const PollImageCleanupException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class GroupRepository {
  Future<LunchGroup> createGroup({
    required String name,
    required List<RestaurantOption> restaurants,
    required DateTime deadline,
  });

  Future<LunchGroup?> findGroup(String inviteCode);

  Future<LunchGroup?> joinGroup({
    required String inviteCode,
    required String memberName,
  });

  Future<LunchGroup> updateDeadline({
    required String inviteCode,
    required DateTime deadline,
  });

  Future<LunchGroup> updatePoll({
    required String inviteCode,
    required String name,
    required List<RestaurantOption> restaurants,
    required DateTime deadline,
  });

  Future<void> deletePoll({required String inviteCode});

  Future<LunchGroup> recordVote({
    required String inviteCode,
    required String memberName,
    required String restaurantName,
  });

  Future<List<LunchGroup>> participatedPolls();

  Future<List<LunchNotification>> notifications();

  Future<void> markNotificationRead(String id);

  Future<String> uploadRestaurantImage({
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> deleteRestaurantImage(String imagePath);

  String? restaurantImageUrl(String? imagePath);
}
