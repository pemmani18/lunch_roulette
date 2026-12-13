import 'dart:async';

import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class ResultsPage extends StatefulWidget {
  const ResultsPage({
    required this.store,
    required this.group,
    required this.memberName,
    super.key,
  });

  final GroupRepository store;
  final LunchGroup group;
  final String memberName;

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  late LunchGroup _group;
  String? _deadlineError;
  var _isUpdatingDeadline = false;
  Timer? _deadlineTimer;

  @override
  void initState() {
    super.initState();
    _group = widget.group;
    _scheduleDeadlineRefresh();
  }

  @override
  void dispose() {
    _deadlineTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leadingRestaurant = _group.leadingRestaurant;
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: _group.isClosed
                ? 'POLL CLOSED · ${_group.totalVotes} VOTES'
                : 'LIVE RESULTS · ${_group.totalVotes} VOTES',
            title: _group.isClosed ? 'The lunch decision.' : 'The lunch board.',
            subtitle: 'Here’s where ${_group.name} is leaning.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 10),
          Text(
            'Voting ${_group.isClosed ? 'closed' : 'closes'} ${MaterialLocalizations.of(context).formatFullDate(_group.deadline)} at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_group.deadline))}',
            style: const TextStyle(color: Color(0xFFD8E5FF)),
          ),
          if (_group.myVote != null) ...[
            const SizedBox(height: 8),
            Text(
              'Your vote: ${_group.myVote!.restaurantName}',
              key: const ValueKey('my-vote'),
              style: const TextStyle(color: Color(0xFFFFD8A5)),
            ),
          ],
          if (_deadlineError != null) ...[
            const SizedBox(height: 8),
            Text(
              _deadlineError!,
              style: const TextStyle(color: Color(0xFFFFC7C7)),
            ),
          ],
          if (!_group.isClosed && _group.isCreator) ...[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('edit-results-deadline'),
                onPressed: _isUpdatingDeadline ? null : _editDeadline,
                icon: const Icon(Icons.edit_calendar_rounded),
                label: const Text('Change deadline'),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
              ),
            ),
          ],
          if (leadingRestaurant != null) ...[
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD8A5),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CURRENT RESTAURANT LEADER',
                    style: TextStyle(
                      color: Color(0xFF744622),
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
                      color: Color(0xFF4F2E19),
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 22),
            const Text(
              'No votes have been cast yet.',
              style: TextStyle(color: Colors.white),
            ),
          ],
          const SizedBox(height: 24),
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
          ..._group.restaurants.map(
            (restaurant) =>
                _restaurantTally(context, restaurant, leadingRestaurant),
          ),
          if (!_group.isClosed) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('change-vote'),
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => VotePage(
                      store: widget.store,
                      group: _group,
                      memberName: widget.memberName,
                    ),
                  ),
                ),
                icon: const Icon(Icons.edit_rounded),
                label: Text(
                  _group.myVote == null ? 'Cast my vote' : 'Change my vote',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ),
          ],
          Center(
            child: TextButton(
              key: const ValueKey('another-voter'),
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text(
                'Back to lunch home',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _restaurantTally(
    BuildContext context,
    RestaurantOption restaurant,
    String? leadingRestaurant,
  ) {
    final votes = _group.votesForRestaurant(restaurant.name);
    final isLeading = restaurant.name == leadingRestaurant;
    final totalVotes = _group.totalVotes;
    final imageUrl = widget.store.restaurantImageUrl(restaurant.imagePath);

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
                style: const TextStyle(color: Color(0xFF52617A), fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            restaurant.description,
            style: const TextStyle(color: Color(0xFF52617A)),
          ),
          if (imageUrl != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                imageUrl,
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ],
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

  Future<void> _editDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _group.deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_group.deadline),
    );
    if (time == null || !mounted) return;
    final deadline = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!deadline.isAfter(DateTime.now())) {
      setState(() => _deadlineError = 'Choose a deadline in the future.');
      return;
    }

    setState(() {
      _isUpdatingDeadline = true;
      _deadlineError = null;
    });
    try {
      final updated = await widget.store.updateDeadline(
        inviteCode: _group.inviteCode,
        deadline: deadline,
      );
      if (mounted) {
        setState(() => _group = updated);
        _scheduleDeadlineRefresh();
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _deadlineError = 'Could not change deadline: $error');
      }
    } finally {
      if (mounted) setState(() => _isUpdatingDeadline = false);
    }
  }

  void _scheduleDeadlineRefresh() {
    _deadlineTimer?.cancel();
    if (!_group.isClosed) {
      _deadlineTimer = Timer(_group.deadline.difference(DateTime.now()), () {
        if (mounted) setState(() {});
      });
    }
  }
}
