import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/results_page.dart';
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'UPDATES',
            title: 'Notification center.',
            subtitle: 'Poll closures and lunch decisions, all in one place.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Color(0xFFFFC7C7)),
            ),
          ],
          const SizedBox(height: 22),
          FutureBuilder<List<LunchNotification>>(
            future: _notifications,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Could not load notifications: ${snapshot.error}',
                  style: const TextStyle(color: Color(0xFFFFC7C7)),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.isEmpty) {
                return const Text(
                  'You’re all caught up. New poll updates will appear here.',
                  style: TextStyle(color: Colors.white),
                );
              }
              return Column(
                children: snapshot.data!
                    .map((notification) => _notificationCard(notification))
                    .toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _notificationCard(LunchNotification notification) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: notification.isRead ? Colors.white : const Color(0xFFFFF1D8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        key: ValueKey('notification-${notification.id}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: Icon(
          notification.isRead
              ? Icons.notifications_none_rounded
              : Icons.notifications_active_rounded,
          color: const Color(0xFF315EC4),
        ),
        title: Text(
          notification.title,
          style: const TextStyle(
            color: Color(0xFF172A50),
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${notification.body}\n${MaterialLocalizations.of(context).formatMediumDate(notification.createdAt)}',
          style: const TextStyle(color: Color(0xFF52617A)),
        ),
        isThreeLine: true,
        trailing: _openingId == notification.id
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_right_rounded),
        onTap: _openingId == null
            ? () => _openNotification(notification)
            : null,
      ),
    );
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
      setState(() => _notifications = widget.store.notifications());
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultsPage(
            store: widget.store,
            group: group,
            memberName: widget.memberName,
          ),
        ),
      );
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not open update: $error');
      }
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }
}
