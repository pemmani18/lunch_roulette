class RestaurantOption {
  const RestaurantOption({
    required this.name,
    required this.description,
    this.imagePath,
    this.voteCount = 0,
  });

  final String name;
  final String description;
  final String? imagePath;
  final int voteCount;
}

class LunchVote {
  const LunchVote({required this.memberName, required this.restaurantName});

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
    this.readAt,
  });

  final String id;
  final String groupId;
  final String inviteCode;
  final String title;
  final String body;
  final DateTime createdAt;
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
  final String name;
  final String inviteCode;
  final bool isCreator;
  final List<RestaurantOption> restaurants;
  DateTime deadline;
  LunchVote? myVote;
  final int voteCount;
  final Map<String, LunchVote> _votesByMember = {};
  final Set<String> _participantKeys = {};

  int get totalVotes =>
      _votesByMember.isEmpty ? voteCount : _votesByMember.length;

  bool get isClosed => !DateTime.now().isBefore(deadline);

  Iterable<LunchVote> get votes => _votesByMember.values;

  bool get hasParticipants => _participantKeys.isNotEmpty;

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
    _votesByMember[_memberKey(vote.memberName)] = vote;
    join(vote.memberName);
    myVote = vote;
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
