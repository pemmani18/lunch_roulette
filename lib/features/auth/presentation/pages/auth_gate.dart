import 'package:lunch_roulette/features/group_entry/data/supabase_group_repository.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/user_route_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:material_ui/material_ui.dart';

class SupabaseAuthGate extends StatelessWidget {
  const SupabaseAuthGate({required this.client, super.key});

  final SupabaseClient client;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? client.auth.currentSession;
        if (session == null) return _EmailAuthPage(client: client);

        return UserRoutePage(
          store: SupabaseGroupRepository(client),
          onSignOut: client.auth.signOut,
        );
      },
    );
  }
}

class _EmailAuthPage extends StatefulWidget {
  const _EmailAuthPage({required this.client});

  final SupabaseClient client;

  @override
  State<_EmailAuthPage> createState() => _EmailAuthPageState();
}

class _EmailAuthPageState extends State<_EmailAuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  var _isCreatingAccount = false;
  var _isSubmitting = false;
  String? _message;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 52,
                  color: Color(0xFF315EC4),
                ),
                const SizedBox(height: 20),
                Text(
                  _isCreatingAccount ? 'Create your account' : 'Welcome back',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to join a group or create one. Your account can submit one vote per group.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 28),
                TextField(
                  key: const ValueKey('auth-email-field'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('auth-password-field'),
                  controller: _passwordController,
                  obscureText: true,
                  autofillHints: [
                    _isCreatingAccount
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    helperText: 'Use at least 8 characters.',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage!,
                    key: const ValueKey('auth-error'),
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
                if (_message != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _message!,
                    key: const ValueKey('auth-message'),
                    style: const TextStyle(color: Color(0xFF245A38)),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  key: const ValueKey('auth-submit'),
                  onPressed: _isSubmitting ? null : _submit,
                  child: Text(
                    _isSubmitting
                        ? 'Please wait…'
                        : _isCreatingAccount
                        ? 'Create account'
                        : 'Sign in',
                  ),
                ),
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() {
                          _isCreatingAccount = !_isCreatingAccount;
                          _message = null;
                          _errorMessage = null;
                        }),
                  child: Text(
                    _isCreatingAccount
                        ? 'Already have an account? Sign in'
                        : 'New here? Create an account',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorMessage = 'Enter a valid email address.';
        _message = null;
      });
      return;
    }
    if (password.length < 8) {
      setState(() {
        _errorMessage = 'Password must be at least 8 characters.';
        _message = null;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _message = null;
    });
    try {
      if (_isCreatingAccount) {
        final response = await widget.client.auth.signUp(
          email: email,
          password: password,
        );
        if (response.session == null && mounted) {
          setState(
            () => _message =
                'Check your email to confirm your account, then sign in.',
          );
        }
      } else {
        await widget.client.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Unable to authenticate: $error');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
