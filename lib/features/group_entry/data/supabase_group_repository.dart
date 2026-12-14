import 'dart:typed_data';

import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseGroupRepository implements GroupRepository {
  SupabaseGroupRepository(this._client);

  static const _imageBucket = 'restaurant-images';

  final SupabaseClient _client;

  @override
  Future<LunchGroup> createGroup({
    required String name,
    required List<RestaurantOption> restaurants,
    required DateTime deadline,
  }) async {
    final response = await _client.rpc(
      'create_lunch_group',
      params: {
        'p_group_name': name,
        'p_deadline': deadline.toUtc().toIso8601String(),
        'p_restaurants': restaurants
            .map(
              (restaurant) => {
                'name': restaurant.name,
                'description': restaurant.description,
                'image_path': restaurant.imagePath,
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
  Future<LunchGroup?> joinGroup({
    required String inviteCode,
    required String memberName,
  }) async {
    final response = await _client.rpc(
      'join_lunch_group',
      params: {
        'p_invite_code': inviteCode.trim().toUpperCase(),
        'p_member_name': memberName.trim(),
      },
    );
    if (response == null) return null;
    return _groupFromJson(_asJsonMap(response));
  }

  @override
  Future<LunchGroup> updateDeadline({
    required String inviteCode,
    required DateTime deadline,
  }) async {
    final group = await findGroup(inviteCode);
    if (group == null) {
      throw StateError('The poll no longer exists.');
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
    final response = await _client.rpc(
      'update_lunch_group',
      params: {
        'p_invite_code': inviteCode.trim().toUpperCase(),
        'p_group_name': name.trim(),
        'p_deadline': deadline.toUtc().toIso8601String(),
        'p_restaurants': restaurants
            .map(
              (restaurant) => {
                if (restaurant.id != null) 'id': restaurant.id,
                'name': restaurant.name,
                'description': restaurant.description,
                'image_path': restaurant.imagePath,
              },
            )
            .toList(),
      },
    );
    return _groupFromJson(_asJsonMap(response));
  }

  @override
  Future<void> deletePoll({required String inviteCode}) async {
    final group = await findGroup(inviteCode);
    if (group == null) {
      throw StateError('The poll no longer exists.');
    }
    await _client.rpc(
      'delete_lunch_group',
      params: {'p_invite_code': inviteCode.trim().toUpperCase()},
    );
    final imagePaths = group.restaurants
        .map((restaurant) => restaurant.imagePath)
        .whereType<String>()
        .toSet()
        .toList(growable: false);
    if (imagePaths.isEmpty) return;
    try {
      await _client.storage.from(_imageBucket).remove(imagePaths);
    } on Exception catch (error) {
      throw PollImageCleanupException(
        'The poll was deleted, but some restaurant images could not be removed: $error',
      );
    }
  }

  @override
  Future<LunchGroup> recordVote({
    required String inviteCode,
    required String memberName,
    required String restaurantName,
  }) async {
    await _client.rpc(
      'cast_lunch_vote',
      params: {
        'p_invite_code': inviteCode.trim().toUpperCase(),
        'p_member_name': memberName.trim(),
        'p_restaurant_name': restaurantName,
      },
    );

    final updatedGroup = await findGroup(inviteCode);
    if (updatedGroup == null) {
      throw StateError('The group no longer exists after recording the vote.');
    }
    return updatedGroup;
  }

  @override
  Future<List<LunchGroup>> participatedPolls() async {
    final response = await _client.rpc('get_participated_lunch_polls');
    if (response is! List) {
      throw const FormatException('Supabase returned an invalid poll history.');
    }
    return response
        .map((item) => _groupFromJson(_asJsonMap(item)))
        .toList(growable: false);
  }

  @override
  Future<List<LunchNotification>> notifications() async {
    final response = await _client.rpc('get_lunch_notifications');
    if (response is! List) {
      throw const FormatException('Supabase returned invalid notifications.');
    }
    return response
        .map((item) => _notificationFromJson(_asJsonMap(item)))
        .toList(growable: false);
  }

  @override
  Future<void> markNotificationRead(String id) async {
    await _client.rpc(
      'mark_lunch_notification_read',
      params: {'p_notification_id': id},
    );
  }

  @override
  Future<String> uploadRestaurantImage({
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Sign in before uploading an image.');
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$userId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    await _client.storage
        .from(_imageBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }

  @override
  Future<void> deleteRestaurantImage(String imagePath) async {
    await _client.storage.from(_imageBucket).remove([imagePath]);
  }

  @override
  String? restaurantImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return null;
    return _client.storage.from(_imageBucket).getPublicUrl(imagePath);
  }

  LunchGroup _groupFromJson(Map<String, dynamic> json) {
    final rawRestaurants = json['restaurants'];
    if (rawRestaurants is! List) {
      throw const FormatException('Group response has no restaurant list.');
    }

    final restaurants = rawRestaurants
        .map((item) {
          final restaurant = _asJsonMap(item);
          final name = restaurant['name'];
          final description = restaurant['description'];
          if (name is! String || description is! String) {
            throw const FormatException(
              'Restaurant response is missing required fields.',
            );
          }
          final imagePath = restaurant['image_path'];
          final restaurantId = restaurant['id'];
          if (imagePath != null && imagePath is! String ||
              restaurantId != null && restaurantId is! String) {
            throw const FormatException('Restaurant image path is invalid.');
          }
          return RestaurantOption(
            name: name,
            description: description,
            id: restaurantId as String?,
            imagePath: imagePath as String?,
            voteCount: _asInt(restaurant['vote_count']),
          );
        })
        .toList(growable: false);

    final name = json['name'];
    final inviteCode = json['invite_code'];
    final deadline = json['deadline'];
    if (name is! String || inviteCode is! String || deadline is! String) {
      throw const FormatException('Group response is missing required fields.');
    }
    final rawVote = json['my_vote'];
    final myVote = rawVote == null ? null : _voteFromJson(_asJsonMap(rawVote));
    final id = json['id'];
    final isCreator = json['is_creator'];
    if (id != null && id is! String ||
        isCreator != null && isCreator is! bool) {
      throw const FormatException('Group response has invalid ownership data.');
    }

    return LunchGroup(
      id: id as String?,
      name: name,
      inviteCode: inviteCode,
      isCreator: isCreator as bool? ?? false,
      deadline: DateTime.parse(deadline).toLocal(),
      myVote: myVote,
      restaurants: List.unmodifiable(restaurants),
      voteCount: _asInt(json['vote_count']),
    );
  }

  LunchVote _voteFromJson(Map<String, dynamic> json) {
    final memberName = json['member_name'];
    final restaurantName = json['restaurant_name'];
    final restaurantId = json['restaurant_id'];
    final voteId = json['vote_id'];
    if (memberName is! String ||
        restaurantName is! String ||
        restaurantId is! String ||
        voteId is! String) {
      throw const FormatException('Your vote is missing required fields.');
    }
    return LunchVote(
      voteId: voteId,
      restaurantId: restaurantId,
      memberName: memberName,
      restaurantName: restaurantName,
    );
  }

  LunchNotification _notificationFromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final groupId = json['group_id'];
    final inviteCode = json['invite_code'];
    final title = json['title'];
    final body = json['body'];
    final type = json['notification_type'];
    final createdAt = json['created_at'];
    final readAt = json['read_at'];
    if (id is! String ||
        groupId is! String ||
        inviteCode is! String ||
        title is! String ||
        body is! String ||
        type is! String ||
        createdAt is! String ||
        readAt != null && readAt is! String) {
      throw const FormatException('Notification response is invalid.');
    }
    return LunchNotification(
      id: id,
      groupId: groupId,
      inviteCode: inviteCode,
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.parse(createdAt).toLocal(),
      readAt: readAt == null
          ? null
          : DateTime.parse(readAt as String).toLocal(),
    );
  }

  Map<String, dynamic> _asJsonMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Supabase returned an invalid response.');
  }

  int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw const FormatException('Supabase returned an invalid vote count.');
  }
}
