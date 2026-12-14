import 'dart:async';

import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/edit_poll_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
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
  var _isDeleting = false;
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
            style: const TextStyle(color: AppPalette.textSoft),
          ),
          if (_group.myVote != null) ...[
            const SizedBox(height: 8),
            Text(
              'Your vote: ${_group.myVote!.restaurantName}',
              key: const ValueKey('my-vote'),
              style: const TextStyle(color: AppPalette.food),
            ),
          ],
          if (_deadlineError != null) ...[
            const SizedBox(height: 8),
            Text(
              _deadlineError!,
              style: const TextStyle(color: Color(0xFFFFC7C7)),
            ),
          ],
          if (_group.isCreator) ...[
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    key: const ValueKey('edit-poll-details'),
                    onPressed: _isDeleting ? null : _editPoll,
                    icon: const Icon(Icons.edit_rounded),
                    label: Text(
                      _group.isClosed ? 'Reopen & edit' : 'Edit poll',
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppPalette.text,
                    ),
                  ),
                  TextButton.icon(
                    key: const ValueKey('delete-poll'),
                    onPressed: _isDeleting ? null : _deletePoll,
                    icon: _isDeleting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete poll'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFFFC7C7),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (leadingRestaurant != null) ...[
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppPalette.surfaceRaised,
                borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
                border: Border.all(
                  color: AppPalette.cyan.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CURRENT RESTAURANT LEADER',
                    style: TextStyle(
                      color: AppPalette.cyan,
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
                      color: AppPalette.text,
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
              style: TextStyle(color: AppPalette.textSoft),
            ),
          ],
          const SizedBox(height: 24),
          const Text(
            'RESTAURANT TALLY',
            style: TextStyle(
              color: AppPalette.text,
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
                  foregroundColor: AppPalette.cyan,
                  side: const BorderSide(color: AppPalette.border),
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
                style: TextStyle(color: AppPalette.text),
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
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppPalette.radius),
        border: Border.all(color: AppPalette.border),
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
                    color: AppPalette.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$votes ${votes == 1 ? 'vote' : 'votes'}',
                style: const TextStyle(color: AppPalette.cyan, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            restaurant.description,
            style: const TextStyle(color: AppPalette.textSoft),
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
            color: isLeading ? AppPalette.blue : AppPalette.cyan,
            backgroundColor: AppPalette.border,
          ),
        ],
      ),
    );
  }

  Future<void> _editPoll() async {
    final updated = await Navigator.of(context).push<LunchGroup>(
      MaterialPageRoute<LunchGroup>(
        builder: (_) => EditPollPage(store: widget.store, group: _group),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _group = updated;
        _deadlineError = null;
      });
      _scheduleDeadlineRefresh();
    }
  }

  Future<void> _deletePoll() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this poll?'),
        content: const Text(
          'The poll, its votes, and its notifications will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep poll'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete-poll'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete poll'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    setState(() {
      _isDeleting = true;
      _deadlineError = null;
    });
    try {
      await widget.store.deletePoll(inviteCode: _group.inviteCode);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on PollImageCleanupException catch (error) {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).popUntil((route) => route.isFirst);
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _deadlineError = 'Could not delete poll: $error');
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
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
