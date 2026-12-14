import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/results_page.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:lunch_roulette/shared/widgets/activity_skeleton.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class PollHistoryPage extends StatefulWidget {
  const PollHistoryPage({
    required this.store,
    required this.memberName,
    this.bottomNavigationBar,
    this.showBackButton = true,
    super.key,
  });

  final GroupRepository store;
  final String memberName;
  final Widget? bottomNavigationBar;
  final bool showBackButton;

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
      maxWidth: 720,
      bottomNavigationBar: widget.bottomNavigationBar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'MY POLLS',
            title: 'Your lunch polls.',
            subtitle:
                'Polls you created and polls you joined, all in one place.',
            onBack: widget.showBackButton
                ? () => Navigator.of(context).maybePop()
                : null,
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<LunchGroup>>(
            future: _polls,
            builder: (context, snapshot) {
              if (!snapshot.hasData &&
                  snapshot.connectionState != ConnectionState.done) {
                return const ActivitySkeleton(rows: 4);
              }
              if (snapshot.hasError) {
                return _errorState(snapshot.error!);
              }
              final polls = snapshot.data!;
              if (polls.isEmpty) return _emptyState();
              final openCount = polls.where((poll) => !poll.isClosed).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _summary(openCount, polls.length - openCount),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'RECENT POLLS',
                          style: TextStyle(
                            color: AppPalette.cyan,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('refresh-poll-history'),
                        tooltip: 'Refresh history',
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh_rounded),
                        color: AppPalette.text,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...polls.indexed.map(
                    (entry) => _pollCard(context, entry.$2, entry.$1),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _summary(int openCount, int closedCount) {
    return Row(
      children: [
        Expanded(
          child: _summaryTile(
            icon: Icons.how_to_vote_rounded,
            label: 'OPEN',
            value: '$openCount',
            accent: AppPalette.cyan,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryTile(
            icon: Icons.task_alt_rounded,
            label: 'DECIDED',
            value: '$closedCount',
            accent: AppPalette.food,
          ),
        ),
      ],
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppPalette.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    color: accent,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pollCard(BuildContext context, LunchGroup group, int index) {
    final selected = group.myVote?.restaurantName ?? 'Vote again to choose';
    final statusColor = group.isClosed ? AppPalette.muted : AppPalette.success;
    return TweenAnimationBuilder<double>(
      key: ValueKey('history-poll-entry-${group.inviteCode}'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + (index * 65)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppPalette.surface,
          borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0A1B3C).withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            key: ValueKey('history-poll-${group.inviteCode}'),
            borderRadius: BorderRadius.circular(20),
            onTap: () => _openPoll(group),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppPalette.surfaceRaised,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: AppPalette.food,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                group.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppPalette.text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: group.isClosed
                                    ? AppPalette.surfaceRaised
                                    : AppPalette.success.withValues(
                                        alpha: 0.14,
                                      ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                group.isClosed ? 'CLOSED' : 'LIVE',
                                style: TextStyle(
                                  color: statusColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          selected,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppPalette.textSoft,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${group.totalVotes} ${group.totalVotes == 1 ? 'vote' : 'votes'} · ${group.restaurants.length} places',
                          style: const TextStyle(
                            color: AppPalette.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: AppPalette.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.fromLTRB(26, 34, 26, 30),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
      ),
      child: const Column(
        children: [
          Icon(Icons.outdoor_grill_rounded, size: 44, color: AppPalette.food),
          SizedBox(height: 14),
          Text(
            'Your table is waiting.',
            style: TextStyle(
              color: AppPalette.text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Join a poll or create one. Your lunch activity will gather here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.textSoft, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _errorState(Object error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppPalette.danger),
          const SizedBox(height: 10),
          Text(
            'Could not load poll history: $error',
            style: const TextStyle(color: AppPalette.text),
          ),
          TextButton.icon(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  void _refresh() {
    final refreshedPolls = widget.store.participatedPolls();
    setState(() {
      _polls = refreshedPolls;
    });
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
    if (mounted) _refresh();
  }
}
