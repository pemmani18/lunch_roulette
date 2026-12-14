import 'dart:async';

import 'package:lunch_roulette/features/auth/domain/legal_policies.dart';
import 'package:lunch_roulette/features/auth/presentation/widgets/policy_consent_card.dart';
import 'package:lunch_roulette/features/group_entry/data/supabase_group_repository.dart';
import 'package:lunch_roulette/features/group_entry/presentation/pages/user_route_page.dart';
import 'package:lunch_roulette/features/group_entry/presentation/widgets/animated_gradient_background.dart';
import 'package:lunch_roulette/shared/theme/app_palette.dart';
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
  var _isPasswordRecovery = false;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery && mounted) {
        setState(() => _isPasswordRecovery = true);
      }
    });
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

        return _PolicyAcceptanceGate(
          client: widget.client,
          child: UserRoutePage(
            store: SupabaseGroupRepository(widget.client),
            client: widget.client,
            onSignOut: widget.client.auth.signOut,
          ),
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
  var _hasAcceptedPolicies = false;
  var _isSubmitting = false;
  var _isPasswordVisible = false;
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
                            color: AppPalette.blue,
                            borderRadius: BorderRadius.circular(14),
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
                      ],
                    ),
                    const SizedBox(height: 32),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        height: 156,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/images/lunch-bowl.jpg',
                              fit: BoxFit.cover,
                              semanticLabel: 'A fresh lunch bowl',
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x20070C1B),
                                    Color(0xE8070C1B),
                                  ],
                                ),
                              ),
                            ),
                            const Positioned(
                              left: 18,
                              right: 18,
                              bottom: 16,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.restaurant_menu_rounded,
                                    color: AppPalette.food,
                                    size: 26,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'A better lunch,\npicked together.',
                                      style: TextStyle(
                                        color: AppPalette.text,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 17,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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
                        color: AppPalette.textSoft,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppPalette.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppPalette.border),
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
                              obscureText: !_isPasswordVisible,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.done,
                              autofillHints: [
                                _isCreatingAccount
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              decoration: InputDecoration(
                                labelText: 'Password',
                                helperText: 'Use at least 8 characters.',
                                prefixIcon: Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  tooltip: _isPasswordVisible
                                      ? 'Hide password'
                                      : 'Show password',
                                  onPressed: () => setState(
                                    () => _isPasswordVisible =
                                        !_isPasswordVisible,
                                  ),
                                  icon: Icon(
                                    _isPasswordVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                ),
                                border: OutlineInputBorder(),
                              ),
                              onSubmitted: (_) => _submit(),
                            ),
                            if (_isCreatingAccount) ...[
                              const SizedBox(height: 16),
                              PolicyConsentCard(
                                accepted: _hasAcceptedPolicies,
                                onChanged: (accepted) => setState(
                                  () =>
                                      _hasAcceptedPolicies = accepted ?? false,
                                ),
                              ),
                            ],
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
                                style: const TextStyle(
                                  color: AppPalette.danger,
                                ),
                              ),
                            ],
                            if (_message != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _message!,
                                key: const ValueKey('auth-message'),
                                style: const TextStyle(
                                  color: Color(0xFF245A38),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            FilledButton(
                              key: const ValueKey('auth-submit'),
                              onPressed:
                                  _isSubmitting ||
                                      (_isCreatingAccount &&
                                          !_hasAcceptedPolicies)
                                  ? null
                                  : _submit,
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
                                      _hasAcceptedPolicies = false;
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
    if (_isCreatingAccount && !_hasAcceptedPolicies) {
      setState(() {
        _errorMessage =
            'Review and accept the policies before creating an account.';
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
        final currentVersions = await widget.client.rpc(
          'get_current_policy_versions',
        );
        if (!_matchesCurrentPolicyVersions(currentVersions)) {
          if (mounted) {
            setState(
              () => _errorMessage = 'The policy documents have changed. Update the app to review the current versions before creating an account.',
            );
          }
          return;
        }
        final response = await widget.client.auth.signUp(
          email: email,
          password: password,
          data: {'legal_policy_versions': LegalPolicies.versionMap},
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

  bool _matchesCurrentPolicyVersions(Object? value) {
    if (value is! Map || value.length != LegalPolicies.versionMap.length) {
      return false;
    }
    return LegalPolicies.versionMap.entries.every(
      (entry) => value[entry.key] == entry.value,
    );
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

class _PolicyAcceptanceGate extends StatefulWidget {
  const _PolicyAcceptanceGate({required this.client, required this.child});

  final SupabaseClient client;
  final Widget child;

  @override
  State<_PolicyAcceptanceGate> createState() => _PolicyAcceptanceGateState();
}

class _PolicyAcceptanceGateState extends State<_PolicyAcceptanceGate> {
  late Future<_PolicyStatus> _status;

  @override
  void initState() {
    super.initState();
    _status = _loadStatus();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_PolicyStatus>(
      future: _status,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _PolicyStatusError(
            message: 'Could not verify policy acceptance: ${snapshot.error}',
            onRetry: _reload,
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final status = snapshot.data!;
        if (!status.appIsCurrent) {
          return _PolicyStatusError(
            message: 'The current policy versions require an app update. Update the app to review and accept them.',
            onRetry: _reload,
          );
        }
        if (status.isAccepted) return widget.child;
        return _PolicyReacceptPage(client: widget.client, onAccepted: _reload);
      },
    );
  }

  Future<_PolicyStatus> _loadStatus() async {
    final response = await widget.client.rpc('get_policy_acceptance_status');
    if (response is! Map) {
      throw const FormatException('Policy acceptance status is invalid.');
    }
    final data = Map<String, dynamic>.from(response);
    final current = _stringMap(data['current_versions']);
    final accepted = _stringMap(data['accepted_versions']);
    final appIsCurrent =
        current.length == LegalPolicies.versionMap.length &&
        LegalPolicies.versionMap.entries.every(
          (entry) => current[entry.key] == entry.value,
        );
    final isAccepted =
        appIsCurrent &&
        accepted.length == LegalPolicies.versionMap.length &&
        LegalPolicies.versionMap.entries.every(
          (entry) => accepted[entry.key] == entry.value,
        );
    return _PolicyStatus(appIsCurrent: appIsCurrent, isAccepted: isAccepted);
  }

  void _reload() {
    final status = _loadStatus();
    setState(() {
      _status = status;
    });
  }

  Map<String, String> _stringMap(Object? value) {
    if (value is! Map) return const {};
    return value.map(
      (key, version) => MapEntry(key.toString(), version.toString()),
    );
  }
}

class _PolicyStatus {
  const _PolicyStatus({required this.appIsCurrent, required this.isAccepted});

  final bool appIsCurrent;
  final bool isAccepted;
}

class _PolicyReacceptPage extends StatefulWidget {
  const _PolicyReacceptPage({required this.client, required this.onAccepted});

  final SupabaseClient client;
  final VoidCallback onAccepted;

  @override
  State<_PolicyReacceptPage> createState() => _PolicyReacceptPageState();
}

class _PolicyReacceptPageState extends State<_PolicyReacceptPage> {
  var _accepted = false;
  var _isSaving = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      color: AppPalette.cyan,
                      size: 44,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Our policies have changed.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Please review the updated versions and accept them to continue.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppPalette.textSoft, height: 1.5),
                    ),
                    const SizedBox(height: 22),
                    PolicyConsentCard(
                      accepted: _accepted,
                      onChanged: (accepted) =>
                          setState(() => _accepted = accepted ?? false),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(color: AppPalette.danger),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: !_accepted || _isSaving ? null : _save,
                      child: Text(
                        _isSaving ? 'Saving…' : 'Accept and continue',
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

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.client.rpc(
        'accept_current_policy_versions',
        params: {'p_versions': LegalPolicies.versionMap},
      );
      widget.onAccepted();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = 'Could not save acceptance: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _PolicyStatusError extends StatelessWidget {
  const _PolicyStatusError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.policy_outlined,
                    color: AppPalette.cyan,
                    size: 44,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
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
                      color: AppPalette.cyan,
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
                        style: const TextStyle(color: AppPalette.danger),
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
