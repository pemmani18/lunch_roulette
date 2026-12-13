import 'package:flutter/services.dart';
import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class GroupReadyPage extends StatelessWidget {
  const GroupReadyPage({
    required this.store,
    required this.group,
    super.key,
  });

  final MockGroupStore store;
  final LunchGroup group;

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'GROUP IS READY',
            title: 'Let the crew decide.',
            subtitle:
                'Share this invite code with everyone who should vote in ${group.name}.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 32),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR INVITE CODE',
                  style: TextStyle(
                    color: Color(0xFF52617A),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        group.inviteCode,
                        key: const ValueKey('invite-code'),
                        style: const TextStyle(
                          color: Color(0xFF173FA6),
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 5,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      key: const ValueKey('copy-invite-code'),
                      tooltip: 'Copy invite code',
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: group.inviteCode),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Invite code copied')),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${group.restaurants.length} restaurants · ${group.restaurants.fold<int>(0, (total, restaurant) => total + restaurant.dishes.length)} dishes',
                  style: const TextStyle(color: Color(0xFF52617A)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: Color(0xFFB8D5FF)),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'This mock stores groups on this device only. Codes will not work on another device.',
                    style: TextStyle(
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('vote-as-host'),
              onPressed: () => _openBallot(context, 'Host'),
              icon: const Icon(Icons.how_to_vote_rounded),
              label: const Text('Preview ballot as host'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB8D5FF),
                foregroundColor: const Color(0xFF10275D),
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              key: const ValueKey('return-home'),
              onPressed: () => Navigator.of(context).popUntil(
                (route) => route.isFirst,
              ),
              child: const Text(
                'Back home to join with another name',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openBallot(BuildContext context, String memberName) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VotePage(
          store: store,
          group: group,
          memberName: memberName,
        ),
      ),
    );
  }
}
