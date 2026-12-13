import 'package:flutter/services.dart';
import 'package:lunch_roulette/features/group_entry/data/mock_group_store.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/vote_page.dart';
import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';

class JoinGroupPage extends StatefulWidget {
  const JoinGroupPage({required this.store, super.key});

  final MockGroupStore store;

  @override
  State<JoinGroupPage> createState() => _JoinGroupPageState();
}

class _JoinGroupPageState extends State<JoinGroupPage> {
  final _inviteCodeController = TextEditingController();
  final _memberNameController = TextEditingController();
  String? _errorMessage;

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
            label: 'Six-character invite code',
            child: TextField(
              key: const ValueKey('join-code-field'),
              controller: _inviteCodeController,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                LengthLimitingTextInputFormatter(6),
              ],
              style: const TextStyle(
                color: Color(0xFF173FA6),
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 5,
              ),
              decoration: const InputDecoration(
                hintText: 'e.g. 8K2MNP',
                border: InputBorder.none,
                counterText: '',
              ),
              maxLength: 6,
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
              onPressed: _joinGroup,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Show me the options'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB8D5FF),
                foregroundColor: const Color(0xFF10275D),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF52617A),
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

  void _joinGroup() {
    final code = _inviteCodeController.text.trim().toUpperCase();
    final memberName = _memberNameController.text.trim();
    if (code.length != 6 || memberName.isEmpty) {
      setState(
        () => _errorMessage = 'Enter a six-character code and your name.',
      );
      return;
    }

    final group = widget.store.findGroup(code);
    if (group == null) {
      setState(
        () => _errorMessage = 'We couldn’t find that group on this device. Check the code or create a group here first.',
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            VotePage(store: widget.store, group: group, memberName: memberName),
      ),
    );
  }
}
