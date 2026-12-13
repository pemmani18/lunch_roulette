import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/results_page.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class PollHistoryPage extends StatefulWidget {
  const PollHistoryPage({
    required this.store,
    required this.memberName,
    super.key,
  });

  final GroupRepository store;
  final String memberName;

  @override
  State<PollHistoryPage> createState() => _PollHistoryPageState();
}

class _PollHistoryPageState extends State<PollHistoryPage> {
  late Future<List<LunchGroup>> _polls;

  @override
  void initState() {
    super.initState();
    _polls = widget.store.participatedPolls();
  }

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'YOUR LUNCHES',
            title: 'Poll history.',
            subtitle: 'Results from polls you have participated in.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 22),
          FutureBuilder<List<LunchGroup>>(
            future: _polls,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Could not load poll history: ${snapshot.error}',
                  style: const TextStyle(color: Color(0xFFFFC7C7)),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final polls = snapshot.data!;
              if (polls.isEmpty) {
                return const Text(
                  'Your participated polls will show up here after you vote.',
                  style: TextStyle(color: Colors.white),
                );
              }
              return Column(
                children: polls
                    .map((group) => _pollCard(context, group))
                    .toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _pollCard(BuildContext context, LunchGroup group) {
    final selected = group.myVote?.restaurantName ?? 'No vote submitted';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        key: ValueKey('history-poll-${group.inviteCode}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        title: Text(
          group.name,
          style: const TextStyle(
            color: Color(0xFF172A50),
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${group.isClosed ? 'Closed' : 'Open'} · $selected · ${group.totalVotes} ${group.totalVotes == 1 ? 'vote' : 'votes'}',
          style: const TextStyle(color: Color(0xFF52617A)),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _openPoll(group),
      ),
    );
  }

  Future<void> _openPoll(LunchGroup group) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultsPage(
          store: widget.store,
          group: group,
          memberName: widget.memberName,
        ),
      ),
    );
    if (mounted) setState(() => _polls = widget.store.participatedPolls());
  }
}
