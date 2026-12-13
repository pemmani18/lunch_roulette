import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class ResultsPage extends StatelessWidget {
  const ResultsPage({
    required this.store,
    required this.group,
    required this.memberName,
    super.key,
  });

  final MockGroupStore store;
  final LunchGroup group;
  final String memberName;

  @override
  Widget build(BuildContext context) {
    final leadingRestaurant = group.leadingRestaurant!;
    final leadingDish = group.leadingDishFor(leadingRestaurant);

    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'VOTE RECEIVED · ${group.totalVotes} TOTAL',
            title: 'The lunch board.',
            subtitle: 'Nice one, $memberName. Here’s where the group is leaning.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFB8D5FF),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CURRENT RESTAURANT LEADER',
                  style: TextStyle(
                    color: Color(0xFF304B7A),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  leadingRestaurant,
                  key: const ValueKey('leading-restaurant'),
                  style: const TextStyle(
                    color: Color(0xFF10275D),
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (leadingDish != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    'Top dish: $leadingDish',
                    key: const ValueKey('leading-dish'),
                    style: const TextStyle(
                      color: Color(0xFF304B7A),
                      fontSize: 15,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 26),
          const Text(
            'RESTAURANT TALLY',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          ...group.restaurants.map(
            (restaurant) => _restaurantTally(
              restaurant,
              leadingRestaurant,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('change-vote'),
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => VotePage(
                    store: store,
                    group: group,
                    memberName: memberName,
                  ),
                ),
              ),
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Change my vote'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ),
          Center(
            child: TextButton(
              key: const ValueKey('another-voter'),
              onPressed: () => Navigator.of(context).popUntil(
                (route) => route.isFirst,
              ),
              child: const Text(
                'Let someone else vote',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _restaurantTally(
    RestaurantOption restaurant,
    String leadingRestaurant,
  ) {
    final votes = group.votesForRestaurant(restaurant.name);
    final isLeading = restaurant.name == leadingRestaurant;
    final totalVotes = group.totalVotes;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  restaurant.name,
                  style: const TextStyle(
                    color: Color(0xFF172A50),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$votes ${votes == 1 ? 'vote' : 'votes'}',
                style: const TextStyle(
                  color: Color(0xFF52617A),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: totalVotes == 0 ? 0 : votes / totalVotes,
            minHeight: 7,
            borderRadius: BorderRadius.circular(10),
            color: isLeading
                ? const Color(0xFF315EC4)
                : const Color(0xFF8CA8DF),
            backgroundColor: const Color(0xFFE8EDF5),
          ),
        ],
      ),
    );
  }
}
