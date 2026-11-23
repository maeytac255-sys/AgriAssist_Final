import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _location = TextEditingController();
  String _role = 'Farmer';
  bool _agree = false;
  bool _obscure = true;
  bool _loading = false;

  static const roles = ['Farmer', 'Agricultural Worker', 'Community Member'];

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please agree to the Terms and Conditions')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await context.read<AuthService>().register({
        'full_name': _fullName.text.trim(),
        'username': _username.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
        'user_type': _role,
        'location': _location.text.trim().isEmpty ? 'Philippines' : _location.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration successful. Please sign in.')),
        );
        context.go('/login');
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } on http.ClientException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not reach the AgriAssist API. Check that the backend is running on http://127.0.0.1:8000.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is String ? error : 'Registration request failed. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BrandLogo(),
            const SizedBox(height: 12),
            const Text(
              'Create Your Account',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const Text(
              'Join the AgriAssist network of rice farmers.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            _field(
              _fullName,
              'Full Name',
              Icons.badge_outlined,
              helperText: 'Enter your complete name.',
              requiredField: true,
              validatorText: 'Full name is required.',
            ),
            _field(
              _username,
              'Username',
              Icons.person_outline,
              helperText: 'Choose a unique username for your account.',
              requiredField: true,
              validatorText: 'Username is required.',
            ),
            _field(
              _email,
              'Email Address',
              Icons.email_outlined,
              helperText: 'Enter a valid email address that you can access.',
              email: true,
              requiredField: true,
              validatorText: 'Enter a valid email address.',
            ),
            _field(
              _password,
              'Password',
              Icons.lock_outline,
              helperText: 'Use at least 8 characters.',
              password: true,
              requiredField: true,
              validatorText: 'Password must contain at least 8 characters.',
            ),
            _field(
              _confirm,
              'Confirm Password',
              Icons.lock_outline,
              helperText: 'Re-enter the same password.',
              password: true,
              confirm: true,
              requiredField: true,
              validatorText: 'Passwords do not match.',
            ),
            _field(
              _location,
              'Location',
              Icons.location_on_outlined,
              helperText: 'Enter your town or barangay.',
              requiredField: true,
              validatorText: 'Location is required.',
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _role,
              items: [
                for (final role in roles) DropdownMenuItem(value: role, child: Text(role)),
              ],
              onChanged: (v) => setState(() => _role = v ?? 'Farmer'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.work_outline),
                hintText: 'Select Role',
                helperText: 'Choose the role that best matches your work.',
              ),
              validator: (v) => (v == null || v.isEmpty) ? 'Please select a role.' : null,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _agree = !_agree),
                child: Row(
                  children: [
                    Checkbox(
                      value: _agree,
                      onChanged: (v) => setState(() => _agree = v ?? false),
                    ),
                    const Expanded(
                      child: Text('I agree to the Terms and Conditions'),
                    ),
                  ],
                ),
              ),
            ),
            FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              child: Text(_loading ? 'Creating account...' : 'Create Account'),
            ),
            const SizedBox(height: 14),
            Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final text = const Text('Already have an account?', style: TextStyle(fontSize: 14));
                  final link = TextButton(
                    onPressed: () => context.go('/login'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Login', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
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
                    final formPanel = WhiteCard(
                      padding: EdgeInsets.zero,
                      child: form,
                    );

                    if (!split) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: formPanel,
                          ),
                          const SizedBox(
                            height: 220,
                            child: IgnorePointer(
                              child: SafeAssetImage('assets/images/register_background (3).png', fit: BoxFit.cover),
                            ),
                          ),
                        ],
                      );
                    }

                    final targetHeight = (MediaQuery.sizeOf(context).height * 0.82).clamp(620.0, 820.0);
                    return SizedBox(
                      height: targetHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: WhiteCard(
                              padding: EdgeInsets.zero,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(vertical: 30),
                                child: form,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: IgnorePointer(
                              child: SafeAssetImage('assets/images/register_background (3).png', fit: BoxFit.cover),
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

  Widget _field(
    TextEditingController controller,
    String hint,
    IconData icon, {
    bool password = false,
    bool email = false,
    bool confirm = false,
    bool requiredField = false,
    String? helperText,
    String? validatorText,
  }) {
    final shouldShowEye = password && !confirm;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        obscureText: password && _obscure,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          hintText: hint,
          helperText: helperText,
          prefixIcon: Icon(icon),
          suffixIcon: shouldShowEye
              ? IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                )
              : null,
        ),
        validator: (v) {
          final value = (v ?? '').trim();
          if (requiredField && value.isEmpty) {
            return validatorText ?? 'This field is required.';
          }
          if (email) {
            if (value.isEmpty) return 'Enter a valid email address.';
            if (!value.contains('@') || !value.contains('.')) {
              return 'Enter a valid email address.';
            }
          }
          if (password && !confirm && value.isNotEmpty && value.length < 8) {
            return 'Password must contain at least 8 characters.';
          }
          if (confirm && value.isNotEmpty && value != _password.text) {
            return 'Passwords do not match.';
          }
          return null;
        },
      ),
    );
  }
}
