class RestaurantOption {
  const RestaurantOption({required this.name, required this.dishes});

  final String name;
  final List<String> dishes;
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
  });

  final String name;
  final String inviteCode;
  final List<RestaurantOption> restaurants;
  final Map<String, LunchVote> _votesByMember = {};

  int get totalVotes => _votesByMember.length;

  Iterable<LunchVote> get votes => _votesByMember.values;

  void recordVote(LunchVote vote) {
    _votesByMember[_memberKey(vote.memberName)] = vote;
  }

  int votesForRestaurant(String restaurantName) => _votesByMember.values
      .where((vote) => vote.restaurantName == restaurantName)
      .length;

  int votesForDish(String restaurantName, String dishName) =>
      _votesByMember.values
          .where(
            (vote) =>
                vote.restaurantName == restaurantName &&
                vote.dishName == dishName,
          )
          .length;

  String? get leadingRestaurant {
    if (totalVotes == 0) return null;

    return restaurants
        .map((restaurant) => restaurant.name)
        .reduce(
          (leader, candidate) => votesForRestaurant(candidate) >
                  votesForRestaurant(leader)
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
