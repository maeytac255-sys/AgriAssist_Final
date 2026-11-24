import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = false;
  bool _loading = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await context.read<AuthService>().login(_username.text.trim(), _password.text);
      if (mounted) context.go('/dashboard');
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to reach the AgriAssist API. Start the backend on port 8000.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _oauth(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$provider login is not configured. OAuth credentials are required.')),
    );
  }

  Future<void> _showForgotPassword() async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (_) => const _PasswordResetDialog(),
    );
    if (reset == true && mounted) {
      _password.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated. Sign in with your new password.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BrandLogo(),
            const SizedBox(height: 18),
            const Text('Welcome Back!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const Text('Login to continue to AgriAssist', style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 20),
            TextFormField(
              controller: _username,
              decoration: const InputDecoration(
                hintText: 'Email or Username',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter username or email' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
              validator: (v) => (v == null || v.isEmpty) ? 'Enter password' : null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(value: _remember, onChanged: (v) => setState(() => _remember = v ?? false)),
                const Text('Remember Me'),
                const Spacer(),
                TextButton(
                  onPressed: _showForgotPassword,
                  child: const Text('Forgot Password?'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              child: Text(_loading ? 'Signing in...' : 'Login'),
            ),
            const SizedBox(height: 16),
            const Center(child: Text('or', style: TextStyle(color: AppColors.muted))),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _oauth('Google'),
              icon: const Icon(Icons.g_mobiledata),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _oauth('Facebook'),
              icon: const Icon(Icons.facebook),
              label: const Text('Continue with Facebook'),
            ),
            const SizedBox(height: 16),
            Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final text = const Text("Don't have an account?", style: TextStyle(fontSize: 14));
                  final link = TextButton(
                    onPressed: () => context.go('/register'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Register Here', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  );
                  if (constraints.maxWidth < 360) {
                    return Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [text, link],
                    );
                  }
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [text, const SizedBox(width: 4), link],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: Container(
        color: const Color(0xFFF3F7F1),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(color: Color(0x18000000), blurRadius: 24, offset: Offset(0, 18)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final split = constraints.maxWidth >= 900;
                    if (!split) {
                      return Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: WhiteCard(
                              padding: EdgeInsets.zero,
                              child: form,
                            ),
                          ),
                          const SizedBox(
                            height: 220,
                            child: IgnorePointer(
                              child: SafeAssetImage('assets/images/login_background (2).png', fit: BoxFit.cover),
                            ),
                          ),
                        ],
                      );
                    }

                    final targetHeight = (MediaQuery.sizeOf(context).height * 0.8).clamp(620.0, 820.0);
                    return SizedBox(
                      height: targetHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: WhiteCard(
                              padding: EdgeInsets.zero,
                              child: form,
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: IgnorePointer(
                              child: SafeAssetImage('assets/images/login_background (2).png', fit: BoxFit.cover),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog();

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final _email = TextEditingController();
  final _token = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _requested = false;
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _requestReset() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthService>().api.requestPasswordReset(email);
      if (mounted) setState(() => _requested = true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) {
        setState(
          () =>
              _error = 'Unable to reach the AgriAssist API. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitReset() async {
    final token = _token.text.trim();
    final password = _password.text;
    if (token.isEmpty) {
      setState(() => _error = 'Enter the reset token from your email.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Password must contain at least 8 characters.');
      return;
    }
    if (password != _confirmation.text) {
      setState(() => _error = 'The passwords do not match.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AuthService>().api.resetPassword(token, password);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) {
        setState(
          () =>
              _error = 'Unable to reach the AgriAssist API. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset your password'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _email,
                enabled: !_requested && !_loading,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Registered email address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              if (_requested) ...[
                const SizedBox(height: 12),
                const Text(
                  'If an account exists for that email, the recovery request has been received. If a reset token arrives, enter it below.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _token,
                  enabled: !_loading,
                  decoration: const InputDecoration(
                    labelText: 'Reset token',
                    prefixIcon: Icon(Icons.key_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  enabled: !_loading,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'New password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmation,
                  enabled: !_loading,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        if (_requested)
          TextButton(
            onPressed: _loading ? null : _requestReset,
            child: const Text('Resend token'),
          ),
        FilledButton(
          onPressed: _loading
              ? null
              : _requested
              ? _submitReset
              : _requestReset,
          child: Text(
            _loading
                ? 'Please wait...'
                : _requested
                ? 'Update password'
                : 'Send reset token',
          ),
        ),
      ],
    );
  }
}
