import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/results_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:lunch_roulette/shared/widgets/activity_skeleton.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class NotificationCenterPage extends StatefulWidget {
  const NotificationCenterPage({
    required this.store,
    required this.memberName,
    super.key,
  });

  final GroupRepository store;
  final String memberName;

  @override
  State<NotificationCenterPage> createState() => _NotificationCenterPageState();
}

class _NotificationCenterPageState extends State<NotificationCenterPage> {
  late Future<List<LunchNotification>> _notifications;
  String? _errorMessage;
  String? _openingId;

  @override
  void initState() {
    super.initState();
    _notifications = widget.store.notifications();
  }

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      maxWidth: 720,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'THE LUNCH LINE',
            title: 'Little updates.',
            subtitle: 'Poll changes and decisions, all gathered in one place.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _inlineError(_errorMessage!),
          ],
          const SizedBox(height: 12),
          FutureBuilder<List<LunchNotification>>(
            future: _notifications,
            builder: (context, snapshot) {
              if (!snapshot.hasData &&
                  snapshot.connectionState != ConnectionState.done) {
                return const ActivitySkeleton(rows: 4);
              }
              if (snapshot.hasError) {
                return _errorState(snapshot.error!);
              }
              final notifications = snapshot.data!;
              if (notifications.isEmpty) return _emptyState();
              final unread = notifications.where((item) => !item.isRead).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _summary(notifications.length, unread),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'LATEST',
                          style: TextStyle(
                            color: AppPalette.cyan,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('refresh-notifications'),
                        tooltip: 'Refresh notifications',
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh_rounded),
                        color: AppPalette.text,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...notifications.indexed.map(
                    (entry) => _notificationCard(entry.$2, entry.$1),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _summary(int total, int unread) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppPalette.blue.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(AppPalette.radius),
            ),
            child: const Icon(
              Icons.notifications_active_outlined,
              color: AppPalette.cyan,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unread == 0
                      ? 'You’re all caught up'
                      : '$unread unread updates',
                  style: const TextStyle(
                    color: AppPalette.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$total ${total == 1 ? 'update' : 'updates'} in your lunch line',
                  style: const TextStyle(color: AppPalette.textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _notificationCard(LunchNotification notification, int index) {
    final isPollUpdate = notification.type == 'poll_updated';
    final accent = isPollUpdate ? AppPalette.cyan : AppPalette.food;
    final background = notification.isRead
        ? AppPalette.surface
        : AppPalette.surfaceRaised;
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(notification.createdAt);
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(notification.createdAt));

    return TweenAnimationBuilder<double>(
      key: ValueKey('notification-entry-${notification.id}'),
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
          color: background,
          borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
          border: Border.all(
            color: notification.isRead
                ? AppPalette.border
                : AppPalette.cyan.withValues(alpha: 0.55),
          ),
          boxShadow: [
            BoxShadow(
              color: AppPalette.canvas.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
          child: InkWell(
            key: ValueKey('notification-${notification.id}'),
            borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
            onTap: _openingId == null
                ? () => _openNotification(notification)
                : null,
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppPalette.radius),
                    ),
                    child: Icon(
                      isPollUpdate
                          ? Icons.edit_notifications_rounded
                          : Icons.celebration_outlined,
                      color: accent,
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
                                notification.title,
                                style: const TextStyle(
                                  color: AppPalette.text,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (!notification.isRead)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          notification.body,
                          style: const TextStyle(
                            color: AppPalette.textSoft,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          '$date · $time',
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
                  _openingId == notification.id
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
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
          Icon(
            Icons.notifications_paused_outlined,
            size: 44,
            color: AppPalette.cyan,
          ),
          SizedBox(height: 14),
          Text(
            'A quiet moment.',
            style: TextStyle(
              color: AppPalette.text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Poll updates and lunch decisions will appear here.',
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
            'Could not load notifications: $error',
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

  Widget _inlineError(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppPalette.surfaceRaised,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(message, style: const TextStyle(color: AppPalette.text)),
  );

  void _refresh() {
    setState(() {
      _errorMessage = null;
      _notifications = widget.store.notifications();
    });
  }

  Future<void> _openNotification(LunchNotification notification) async {
    setState(() {
      _openingId = notification.id;
      _errorMessage = null;
    });
    try {
      await widget.store.markNotificationRead(notification.id);
      final group = await widget.store.findGroup(notification.inviteCode);
      if (group == null) {
        throw StateError(
          'The poll linked to this notification no longer exists.',
        );
      }
      if (!mounted) return;
      final refreshedNotifications = widget.store.notifications();
      setState(() {
        _notifications = refreshedNotifications;
      });
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => notification.type == 'poll_updated' && !group.isClosed
              ? VotePage(
                  store: widget.store,
                  group: group,
                  memberName: widget.memberName,
                )
              : ResultsPage(
                  store: widget.store,
                  group: group,
                  memberName: widget.memberName,
                ),
        ),
      );
      if (mounted) _refresh();
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not open update: $error');
      }
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }
}
