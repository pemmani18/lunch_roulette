import 'package:flutter/services.dart';
import 'package:lunch_roulette/features/group_entry/domain/group_repository.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/results_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class JoinGroupPage extends StatefulWidget {
  const JoinGroupPage({required this.store, super.key});

  final GroupRepository store;

  @override
  State<JoinGroupPage> createState() => _JoinGroupPageState();
}

class _JoinGroupPageState extends State<JoinGroupPage> {
  final _inviteCodeController = TextEditingController();
  final _memberNameController = TextEditingController();
  String? _errorMessage;
  var _isSubmitting = false;

  @override
  void dispose() {
    _inviteCodeController.dispose();
    _memberNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'JOIN THE TABLE',
            title: 'Your vote belongs here.',
            subtitle: 'Enter the code from your group admin and choose what sounds good.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 32),
          _inputCard(
            label: '10-character invite code',
            child: TextField(
              key: const ValueKey('join-code-field'),
              controller: _inviteCodeController,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Fa-f0-9]')),
                LengthLimitingTextInputFormatter(10),
              ],
              style: const TextStyle(
                color: AppPalette.text,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 5,
              ),
              decoration: const InputDecoration(
                hintText: 'e.g. 3FA92C7D10',
                border: InputBorder.none,
                counterText: '',
              ),
              maxLength: 10,
              onChanged: (_) => _clearError(),
            ),
          ),
          const SizedBox(height: 16),
          _inputCard(
            label: 'Your name',
            child: TextField(
              key: const ValueKey('member-name-field'),
              controller: _memberNameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'e.g. Alex',
                border: InputBorder.none,
              ),
              onChanged: (_) => _clearError(),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              key: const ValueKey('join-error'),
              style: const TextStyle(
                color: Color(0xFFFFC7C7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('join-submit'),
              onPressed: _isSubmitting ? null : _joinGroup,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Show me the options'),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.blue,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(54),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputCard({required String label, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(AppPalette.radiusLarge),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppPalette.cyan,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          child,
        ],
      ),
    );
  }

  void _clearError() {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _joinGroup() async {
    final code = _inviteCodeController.text.trim().toUpperCase();
    final memberName = _memberNameController.text.trim();
    if (code.length != 10 || memberName.isEmpty) {
      setState(
        () => _errorMessage = 'Enter a 10-character code and your name.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final group = await widget.store.joinGroup(
        inviteCode: code,
        memberName: memberName,
      );
      if (!mounted) return;
      if (group == null) {
        setState(
          () => _errorMessage = 'We couldn’t find a group for that code.',
        );
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => group.isClosed
              ? ResultsPage(
                  store: widget.store,
                  group: group,
                  memberName: memberName,
                )
              : VotePage(
                  store: widget.store,
                  group: group,
                  memberName: memberName,
                ),
        ),
      );
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not join group: $error');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
