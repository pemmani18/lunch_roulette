class RestaurantOption {
  const RestaurantOption({
    required this.name,
    required this.description,
    this.id,
    this.imagePath,
    this.voteCount = 0,
  });

  final String? id;
  final String name;
  final String description;
  final String? imagePath;
  final int voteCount;
}

class LunchVote {
  const LunchVote({
    required this.memberName,
    required this.restaurantName,
    this.restaurantId,
    this.voteId,
  });

  final String? voteId;
  final String? restaurantId;
  final String memberName;
  final String restaurantName;
}

class LunchNotification {
  const LunchNotification({
    required this.id,
    required this.groupId,
    required this.inviteCode,
    required this.title,
    required this.body,
    required this.createdAt,
    this.type = 'poll_closed',
    this.readAt,
  });

  final String id;
  final String groupId;
  final String inviteCode;
  final String title;
  final String body;
  final DateTime createdAt;
  final String type;
  final DateTime? readAt;

  bool get isRead => readAt != null;
}

class LunchGroup {
  LunchGroup({
    required this.name,
    required this.inviteCode,
    required this.restaurants,
    required this.deadline,
    this.id,
    this.isCreator = false,
    this.myVote,
    this.voteCount = 0,
  });

  final String? id;
  String name;
  final String inviteCode;
  final bool isCreator;
  List<RestaurantOption> restaurants;
  DateTime deadline;
  LunchVote? myVote;
  final int voteCount;
  final Map<String, LunchVote> _votesByMember = {};
  final Map<String, String> _voteIdsByMember = {};
  final Set<String> _participantKeys = {};

  int get totalVotes =>
      _votesByMember.isEmpty ? voteCount : _votesByMember.length;

  bool get isClosed => !DateTime.now().isBefore(deadline);

  Iterable<LunchVote> get votes => _votesByMember.values;

  bool get hasParticipants => _participantKeys.isNotEmpty;
  Iterable<String> get participantKeys => _participantKeys;

  String? get leadingRestaurant {
    if (totalVotes == 0) return null;

    return restaurants
        .map((restaurant) => restaurant.name)
        .reduce(
          (leader, candidate) =>
              votesForRestaurant(candidate) > votesForRestaurant(leader)
              ? candidate
              : leader,
        );
  }

  void recordVote(LunchVote vote) {
    final key = _memberKey(vote.memberName);
    _votesByMember[key] = vote;
    if (vote.voteId != null) _voteIdsByMember[key] = vote.voteId!;
    join(vote.memberName);
    myVote = vote;
  }

  LunchVote? voteForMember(String memberName) =>
      _votesByMember[_memberKey(memberName)];

  String? voteIdForMember(String memberName) =>
      _voteIdsByMember[_memberKey(memberName)];

  void updateDetails({
    required String name,
    required List<RestaurantOption> restaurants,
    required DateTime deadline,
  }) {
    final restaurantsById = {
      for (final restaurant in restaurants)
        if (restaurant.id != null) restaurant.id!: restaurant,
    };
    final restaurantsByName = {
      for (final restaurant in restaurants) restaurant.name: restaurant,
    };
    RestaurantOption? updatedRestaurant(LunchVote vote) =>
        (vote.restaurantId == null
            ? null
            : restaurantsById[vote.restaurantId]) ??
        restaurantsByName[vote.restaurantName];

    for (final entry in _votesByMember.entries.toList()) {
      final vote = entry.value;
      final updatedOption = updatedRestaurant(vote);
      if (updatedOption == null) {
        _votesByMember.remove(entry.key);
      } else {
        _votesByMember[entry.key] = LunchVote(
          voteId: vote.voteId,
          restaurantId: updatedOption.id,
          memberName: vote.memberName,
          restaurantName: updatedOption.name,
        );
      }
    }
    if (myVote != null) {
      final updatedOption = updatedRestaurant(myVote!);
      myVote = updatedOption == null
          ? null
          : LunchVote(
              voteId: myVote!.voteId,
              restaurantId: updatedOption.id,
              memberName: myVote!.memberName,
              restaurantName: updatedOption.name,
            );
    }
    this.name = name;
    this.restaurants = List.unmodifiable(restaurants);
    this.deadline = deadline;
  }

  void join(String memberName) {
    _participantKeys.add(_memberKey(memberName));
  }

  int votesForRestaurant(String restaurantName) {
    if (_votesByMember.isNotEmpty) {
      return _votesByMember.values
          .where((vote) => vote.restaurantName == restaurantName)
          .length;
    }

    return restaurants
            .where((restaurant) => restaurant.name == restaurantName)
            .firstOrNull
            ?.voteCount ??
        0;
  }

  static String _memberKey(String name) => name.trim().toLowerCase();
}
