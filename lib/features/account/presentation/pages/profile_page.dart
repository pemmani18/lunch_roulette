import 'package:lunch_roulette/shared/widgets/app_page_shell.dart';
import 'package:lunch_roulette/shared/widgets/page_heading.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({required this.client, super.key});

  final SupabaseClient client;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController _nameController;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  String? _message;
  String? _errorMessage;
  var _isSavingProfile = false;
  var _isChangingPassword = false;

  @override
  void initState() {
    super.initState();
    final metadataName =
        widget.client.auth.currentUser?.userMetadata?['display_name'];
    _nameController = TextEditingController(
      text: metadataName is String ? metadataName : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.client.auth.currentUser?.email ?? '';
    return AppPageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeading(
            eyebrow: 'YOUR ACCOUNT',
            title: 'Profile & security.',
            subtitle: 'Keep your name and sign-in details up to date.',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: 24),
          _sectionCard(
            title: 'PROFILE',
            children: [
              TextField(
                key: const ValueKey('profile-name'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Display name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                child: Text(email),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('save-profile'),
                  onPressed: _isSavingProfile ? null : _saveProfile,
                  child: Text(_isSavingProfile ? 'Saving…' : 'Save profile'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _sectionCard(
            title: 'CHANGE PASSWORD',
            children: [
              TextField(
                key: const ValueKey('current-password'),
                controller: _currentPassword,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(
                  labelText: 'Current password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('new-password'),
                controller: _newPassword,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: const InputDecoration(
                  labelText: 'New password',
                  helperText: 'Use at least 8 characters.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('confirm-new-password'),
                controller: _confirmPassword,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const ValueKey('change-password'),
                  onPressed: _isChangingPassword ? null : _changePassword,
                  child: Text(
                    _isChangingPassword ? 'Updating…' : 'Change password',
                  ),
                ),
              ),
            ],
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              key: const ValueKey('profile-error'),
              style: const TextStyle(color: Color(0xFFFFC7C7)),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 14),
            Text(
              _message!,
              key: const ValueKey('profile-message'),
              style: const TextStyle(color: Color(0xFFD8E5FF)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF52617A),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Future<void> _saveProfile() async {
    final displayName = _nameController.text.trim();
    if (displayName.isEmpty) {
      setState(() {
        _errorMessage = 'Enter a display name.';
        _message = null;
      });
      return;
    }

    setState(() {
      _isSavingProfile = true;
      _errorMessage = null;
      _message = null;
    });
    try {
      await widget.client.auth.updateUser(
        UserAttributes(data: {'display_name': displayName}),
      );
      if (mounted) setState(() => _message = 'Profile updated.');
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not save profile: $error');
      }
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    final currentPassword = _currentPassword.text;
    final newPassword = _newPassword.text;
    if (currentPassword.isEmpty ||
        newPassword.length < 8 ||
        newPassword != _confirmPassword.text) {
      setState(() {
        _errorMessage = 'Enter your current password, a new password of at least 8 characters, and matching confirmation.';
        _message = null;
      });
      return;
    }
    final user = widget.client.auth.currentUser;
    final email = user?.email;
    if (email == null) {
      setState(() {
        _errorMessage =
            'Your signed-in account does not have an email address.';
        _message = null;
      });
      return;
    }

    setState(() {
      _isChangingPassword = true;
      _errorMessage = null;
      _message = null;
    });
    try {
      await widget.client.auth.signInWithPassword(
        email: email,
        password: currentPassword,
      );
      await widget.client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      if (mounted) setState(() => _message = 'Password changed.');
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not change password: $error');
      }
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }
}
