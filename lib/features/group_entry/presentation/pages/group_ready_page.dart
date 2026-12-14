import 'dart:async';

import 'package:flutter/services.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/domain/models/lunch_group.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class GroupReadyPage extends StatefulWidget {
  const GroupReadyPage({required this.store, required this.group, super.key});

  final GroupRepository store;
  final LunchGroup group;

  @override
  State<GroupReadyPage> createState() => _GroupReadyPageState();
}

class _GroupReadyPageState extends State<GroupReadyPage> {
  late LunchGroup _group;
  String? _errorMessage;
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
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'GROUP IS READY',
            title: 'Let the crew decide.',
            subtitle:
                'Share this invite code with everyone who should vote in ${_group.name}.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 32),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
              border: Border.all(color: AppPalette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR INVITE CODE',
                  style: TextStyle(
                    color: AppPalette.cyan,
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
                        _group.inviteCode,
                        key: const ValueKey('invite-code'),
                        style: const TextStyle(
                          color: AppPalette.text,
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
                          ClipboardData(text: _group.inviteCode),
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
                  '${_group.restaurants.length} restaurant options · 10-character invite code',
                  style: const TextStyle(color: AppPalette.muted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: AppPalette.cyan),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Closes ${MaterialLocalizations.of(context).formatFullDate(_group.deadline)} at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_group.deadline))}',
                        style: const TextStyle(color: AppPalette.textSoft),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('edit-group-deadline'),
                      onPressed: _isUpdatingDeadline || _group.isClosed
                          ? null
                          : _editDeadline,
                      child: const Text('Edit'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              key: const ValueKey('deadline-error'),
              style: const TextStyle(color: Color(0xFFFFC7C7)),
            ),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(AppPalette.radius),
              border: Border.all(color: AppPalette.border),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: AppPalette.cyan),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Anyone with this code can join and vote. Share it only with your group.',
                    style: TextStyle(color: AppPalette.textSoft, height: 1.4),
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
                backgroundColor: AppPalette.blue,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              key: const ValueKey('return-home'),
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text(
                'Back to group list',
                style: TextStyle(color: AppPalette.text),
              ),
            ),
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
      setState(() => _errorMessage = 'Choose a deadline in the future.');
      return;
    }

    setState(() {
      _isUpdatingDeadline = true;
      _errorMessage = null;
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
        setState(() => _errorMessage = 'Could not change deadline: $error');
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

  void _openBallot(BuildContext context, String memberName) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VotePage(
          store: widget.store,
          group: _group,
          memberName: memberName,
        ),
      ),
    );
  }
}
