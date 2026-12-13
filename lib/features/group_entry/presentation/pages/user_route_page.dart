import 'package:lunch_roulette/features/account/presentation/pages/profile_page.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/create_group_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/join_group_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/notification_center_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/poll_history_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/widgets/choice_card.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserRoutePage extends StatelessWidget {
  const UserRoutePage({
    required this.store,
    this.client,
    this.pushSetupError,
    this.onSignOut,
    super.key,
  });

  final GroupRepository store;
  final SupabaseClient? client;
  final String? pushSetupError;
  final Future<void> Function()? onSignOut;

  @override
  Widget build(BuildContext context) {
    final user = client?.auth.currentUser;
    final metadataName = user?.userMetadata?['display_name'];
    final memberName = metadataName is String && metadataName.trim().isNotEmpty
        ? metadataName.trim()
        : user?.email?.split('@').first ?? 'You';
    return AppPageShell(
      maxWidth: 960,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 700;
          final cardWidth = isWide
              ? ((constraints.maxWidth - 20) / 2).clamp(280.0, 470.0).toDouble()
              : constraints.maxWidth;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'LUNCH ROULETTE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    tooltip: 'Account and polls',
                    iconColor: Colors.white,
                    onSelected: (choice) {
                      if (choice == 'notifications') {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NotificationCenterPage(
                              store: store,
                              memberName: memberName,
                            ),
                          ),
                        );
                      } else if (choice == 'history') {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PollHistoryPage(
                              store: store,
                              memberName: memberName,
                            ),
                          ),
                        );
                      } else if (choice == 'profile' && client != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ProfilePage(client: client!),
                          ),
                        );
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'notifications',
                        child: Text('Notifications'),
                      ),
                      const PopupMenuItem(
                        value: 'history',
                        child: Text('My poll history'),
                      ),
                      if (client != null)
                        const PopupMenuItem(
                          value: 'profile',
                          child: Text('Edit profile'),
                        ),
                    ],
                  ),
                  if (onSignOut != null) ...[
                    IconButton(
                      key: const ValueKey('sign-out'),
                      tooltip: 'Sign out',
                      onPressed: onSignOut,
                      icon: const Icon(Icons.logout_rounded),
                      color: Colors.white,
                    ),
                  ],
                ],
              ),
              if (pushSetupError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE9C9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    pushSetupError!,
                    style: const TextStyle(
                      color: Color(0xFF58351D),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 52),
              const Text(
                'GOOD FOOD.\nNO GROUP CHAT DEBATE.',
                style: TextStyle(
                  color: Color(0xFFB8D5FF),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  height: 1.8,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Where should\nyour crew eat?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isWide ? 58 : 46,
                  fontWeight: FontWeight.w800,
                  height: 1.02,
                  letterSpacing: -1.6,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Put the options on the table. Everyone votes. Lunch is decided.',
                style: TextStyle(
                  color: Color(0xFFD8E5FF),
                  fontSize: 17,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),
              Flex(
                key: const ValueKey('choice-layout'),
                direction: isWide ? Axis.horizontal : Axis.vertical,
                children: [
                  ChoiceCard(
                    key: const ValueKey('create-group-action'),
                    width: cardWidth,
                    color: const Color(0xFF1D3D91),
                    miniText: 'YOU’RE RUNNING LUNCH',
                    mainText: 'Create a group',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CreateGroupPage(store: store),
                      ),
                    ),
                  ),
                  SizedBox(width: isWide ? 20 : 0, height: isWide ? 0 : 16),
                  ChoiceCard(
                    key: const ValueKey('join-group-action'),
                    width: cardWidth,
                    color: const Color(0xFF315EC4),
                    miniText: 'GOT A 10-CHARACTER CODE?',
                    mainText: 'Join the vote',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => JoinGroupPage(store: store),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('open-poll-history'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          PollHistoryPage(store: store, memberName: memberName),
                    ),
                  ),
                  icon: const Icon(Icons.history_rounded),
                  label: const Text('My participated polls'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Sign in securely · Votes are shared with your group',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 12,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
