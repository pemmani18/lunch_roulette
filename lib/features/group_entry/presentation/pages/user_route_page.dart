import 'package:lunch_roulette/features/account/presentation/pages/profile_page.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/create_group_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/join_group_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/notification_center_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/poll_history_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/widgets/choice_card.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserRoutePage extends StatefulWidget {
  const UserRoutePage({
    required this.store,
    this.client,
    this.onSignOut,
    super.key,
  });

  final GroupRepository store;
  final SupabaseClient? client;
  final Future<void> Function()? onSignOut;

  @override
  State<UserRoutePage> createState() => _UserRoutePageState();
}

class _UserRoutePageState extends State<UserRoutePage> {
  var _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.client?.auth.currentUser;
    final metadataName = user?.userMetadata?['display_name'];
    final memberName = metadataName is String && metadataName.trim().isNotEmpty
        ? metadataName.trim()
        : user?.email?.split('@').first ?? 'You';
    final bottomNavigationBar = NavigationBar(
      key: const ValueKey('main-bottom-navigation'),
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) {
        setState(() => _selectedIndex = index);
      },
      backgroundColor: AppPalette.midnight,
      indicatorColor: AppPalette.blue.withValues(alpha: 0.24),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: const [
        NavigationDestination(
          key: ValueKey('nav-home'),
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          key: ValueKey('nav-my-polls'),
          icon: Icon(Icons.poll_outlined),
          selectedIcon: Icon(Icons.poll_rounded),
          label: 'My Polls',
        ),
        NavigationDestination(
          key: ValueKey('nav-profile'),
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Profile',
        ),
      ],
    );
    return IndexedStack(
      index: _selectedIndex,
      children: [
        _homeTab(memberName, bottomNavigationBar),
        PollHistoryPage(
          store: widget.store,
          memberName: memberName,
          bottomNavigationBar: bottomNavigationBar,
          showBackButton: false,
        ),
        if (widget.client case final client?)
          ProfilePage(
            client: client,
            bottomNavigationBar: bottomNavigationBar,
            onSignOut: widget.onSignOut,
            showBackButton: false,
          )
        else
          _ProfileUnavailablePage(bottomNavigationBar: bottomNavigationBar),
      ],
    );
  }

  Widget _homeTab(String memberName, Widget bottomNavigationBar) {
    return AppPageShell(
      maxWidth: 960,
      bottomNavigationBar: bottomNavigationBar,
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
                  IconButton(
                    key: const ValueKey('home-notifications'),
                    tooltip: 'Notifications',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationCenterPage(
                          store: widget.store,
                          memberName: memberName,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.notifications_none_rounded),
                    color: Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _HomeHero(isWide: isWide),
              const SizedBox(height: 20),
              Flex(
                key: const ValueKey('choice-layout'),
                direction: isWide ? Axis.horizontal : Axis.vertical,
                children: [
                  ChoiceCard(
                    key: const ValueKey('create-group-action'),
                    width: cardWidth,
                    color: AppPalette.surface,
                    miniText: 'YOU’RE RUNNING LUNCH',
                    mainText: 'Create a group',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CreateGroupPage(store: widget.store),
                      ),
                    ),
                  ),
                  SizedBox(width: isWide ? 20 : 0, height: isWide ? 0 : 16),
                  ChoiceCard(
                    key: const ValueKey('join-group-action'),
                    width: cardWidth,
                    color: const Color(0xFF124567),
                    miniText: 'GOT A 10-CHARACTER CODE?',
                    mainText: 'Join the vote',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => JoinGroupPage(store: widget.store),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Sign in securely · Votes are shared with your group',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppPalette.muted,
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

class _ProfileUnavailablePage extends StatelessWidget {
  const _ProfileUnavailablePage({required this.bottomNavigationBar});

  final Widget bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      bottomNavigationBar: bottomNavigationBar,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'YOUR ACCOUNT',
            title: 'Profile.',
            subtitle: 'Profile settings are available when signed in.',
          ),
        ],
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: isWide ? 300 : 260,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/lunch-bowl.jpg',
              fit: BoxFit.cover,
              semanticLabel: 'A colorful fresh lunch bowl',
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x0A070C1B),
                    Color(0x35070C1B),
                    Color(0xF2070C1B),
                  ],
                  stops: [0, 0.4, 1],
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'GOOD FOOD. LESS GROUP CHAT.',
                    style: TextStyle(
                      color: AppPalette.cyan,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'Where should\nyour crew eat?',
                    style: TextStyle(
                      color: AppPalette.text,
                      fontSize: isWide ? 48 : 38,
                      fontWeight: FontWeight.w800,
                      height: 1.02,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Put the options on the table. Everyone votes.',
                    style: TextStyle(
                      color: AppPalette.textSoft,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
