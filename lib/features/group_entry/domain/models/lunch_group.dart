class RestaurantOption {
  const RestaurantOption({
    required this.name,
    required this.dishes,
    this.voteCount = 0,
    this.dishVoteCounts = const {},
  });

  final String name;
  final List<String> dishes;
  final int voteCount;
  final Map<String, int> dishVoteCounts;
}

class LunchVote {
  const LunchVote({
    required this.memberName,
    required this.restaurantName,
    required this.dishName,
  });

  final String memberName;
  final String restaurantName;
  final String dishName;
}

class LunchGroup {
  LunchGroup({
    required this.name,
    required this.inviteCode,
    required this.restaurants,
    this.voteCount = 0,
  });

  final String name;
  final String inviteCode;
  final List<RestaurantOption> restaurants;
  final int voteCount;
  final Map<String, LunchVote> _votesByMember = {};

  int get totalVotes =>
      _votesByMember.isEmpty ? voteCount : _votesByMember.length;

  Iterable<LunchVote> get votes => _votesByMember.values;

  void recordVote(LunchVote vote) {
    _votesByMember[_memberKey(vote.memberName)] = vote;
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

  int votesForDish(String restaurantName, String dishName) {
    if (_votesByMember.isNotEmpty) {
      return _votesByMember.values
          .where(
            (vote) =>
                vote.restaurantName == restaurantName &&
                vote.dishName == dishName,
          )
          .length;
    }

    return restaurants
            .where((restaurant) => restaurant.name == restaurantName)
            .firstOrNull
            ?.dishVoteCounts[dishName] ??
        0;
  }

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

  String? leadingDishFor(String restaurantName) {
    final restaurant = restaurants
        .where((item) => item.name == restaurantName)
        .firstOrNull;
    if (restaurant == null) return null;

    return restaurant.dishes.reduce(
      (leader, candidate) =>
          votesForDish(restaurantName, candidate) >
              votesForDish(restaurantName, leader)
          ? candidate
          : leader,
    );
  }

  static String _memberKey(String name) => name.trim().toLowerCase();
}
