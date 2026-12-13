import 'dart:async';

import 'package:lunch_roulette/features/group_entry/data/supabase_group_repository.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/user_route_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/widgets/animated_gradient_background.dart';
import 'package:lunch_roulette/features/notifications/data/push_notification_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAuthGate extends StatefulWidget {
  const SupabaseAuthGate({required this.client, super.key});

  final SupabaseClient client;

  @override
  State<SupabaseAuthGate> createState() => _SupabaseAuthGateState();
}

class _SupabaseAuthGateState extends State<SupabaseAuthGate> {
  StreamSubscription<AuthState>? _authSubscription;
  final _pushNotificationService = PushNotificationService();
  String? _registeredUserId;
  String? _pushSetupError;
  var _isPasswordRecovery = false;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery && mounted) {
        setState(() => _isPasswordRecovery = true);
      }
      final userId = state.session?.user.id;
      if (userId != null && userId != _registeredUserId) {
        _registeredUserId = userId;
        unawaited(_registerPushToken());
      }
    });
    final userId = widget.client.auth.currentUser?.id;
    if (userId != null) {
      _registeredUserId = userId;
      unawaited(_registerPushToken());
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: widget.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session =
            snapshot.data?.session ?? widget.client.auth.currentSession;
        if (session == null) return _EmailAuthPage(client: widget.client);
        if (_isPasswordRecovery) {
          return _PasswordRecoveryPage(
            client: widget.client,
            onComplete: () => setState(() => _isPasswordRecovery = false),
          );
        }

        return UserRoutePage(
          store: SupabaseGroupRepository(widget.client),
          client: widget.client,
          pushSetupError: _pushSetupError,
          onSignOut: _signOut,
        );
      },
    );
  }

  Future<void> _registerPushToken() async {
    try {
      final result = await _pushNotificationService.initialize(
        SupabaseGroupRepository(widget.client),
      );
      if (mounted) {
        setState(
          () =>
              _pushSetupError = result == PushInitializationResult.notConfigured
              ? 'Push alerts are not configured for this app. Set up Firebase '
                    'to enable them; in-app notifications still work.'
              : null,
        );
      }
    } on Exception catch (error) {
      debugPrint('Push notification setup failed: $error');
      if (mounted) {
        setState(
          () => _pushSetupError =
              'Push alerts could not start. Check the Firebase configuration '
              'and notification permissions.',
        );
      }
    }
  }

  Future<void> _signOut() async {
    try {
      await _pushNotificationService.unregister(
        SupabaseGroupRepository(widget.client),
      );
      await widget.client.auth.signOut();
      _registeredUserId = null;
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _pushSetupError = 'Could not sign out cleanly: $error');
      }
    }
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
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD8A5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.restaurant_menu_rounded,
                            color: Color(0xFF73401F),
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
                      ],
                    ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE9C9),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Row(
                        children: [
                          Text('🥑', style: TextStyle(fontSize: 28)),
                          SizedBox(width: 8),
                          Text('🥗', style: TextStyle(fontSize: 36)),
                          SizedBox(width: 8),
                          Text('🍜', style: TextStyle(fontSize: 28)),
                          SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'A better lunch, picked together.',
                              style: TextStyle(
                                color: Color(0xFF58351D),
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _isCreatingAccount ? 'Join the table.' : 'Welcome back.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isCreatingAccount
                          ? 'Create an account to start deciding on lunch.'
                          : 'Sign in to find your people and pick your next lunch.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFD8E5FF),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCFCFA),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 28,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            key: const ValueKey('auth-email-field'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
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
                              prefixIcon: Icon(Icons.lock_outline_rounded),
                              border: OutlineInputBorder(),
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                          if (!_isCreatingAccount)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                key: const ValueKey('forgot-password'),
                                onPressed: _isSubmitting
                                    ? null
                                    : _sendPasswordReset,
                                child: const Text('Forgot password?'),
                              ),
                            ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorMessage!,
                              key: const ValueKey('auth-error'),
                              style: const TextStyle(color: Colors.red),
                            ),
                          ],
                          if (_message != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _message!,
                              key: const ValueKey('auth-message'),
                              style: const TextStyle(color: Color(0xFF245A38)),
                            ),
                          ],
                          const SizedBox(height: 12),
                          FilledButton(
                            key: const ValueKey('auth-submit'),
                            onPressed: _isSubmitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF244AB3),
                              minimumSize: const Size.fromHeight(52),
                            ),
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
                  ],
                ),
              ),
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

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorMessage = 'Enter your account email first.';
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
      await widget.client.auth.resetPasswordForEmail(email);
      if (mounted) {
        setState(
          () => _message =
              'If that account exists, a password reset link is on its way.',
        );
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not send reset email: $error');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

class _PasswordRecoveryPage extends StatefulWidget {
  const _PasswordRecoveryPage({required this.client, required this.onComplete});

  final SupabaseClient client;
  final VoidCallback onComplete;

  @override
  State<_PasswordRecoveryPage> createState() => _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends State<_PasswordRecoveryPage> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _errorMessage;
  var _isSaving = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.lock_reset_rounded,
                      color: Color(0xFFFFD8A5),
                      size: 52,
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Choose a new password',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      key: const ValueKey('recovery-password'),
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'New password',
                        border: OutlineInputBorder(),
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('recovery-confirm-password'),
                      controller: _confirmController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm new password',
                        border: OutlineInputBorder(),
                        filled: true,
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Color(0xFFFFC7C7)),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      key: const ValueKey('save-recovery-password'),
                      onPressed: _isSaving ? null : _savePassword,
                      child: Text(_isSaving ? 'Updating…' : 'Set new password'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _savePassword() async {
    final password = _passwordController.text;
    if (password.length < 8 || password != _confirmController.text) {
      setState(
        () => _errorMessage =
            'Use at least 8 characters and make sure both entries match.',
      );
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await widget.client.auth.updateUser(UserAttributes(password: password));
      widget.onComplete();
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not update password: $error');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
