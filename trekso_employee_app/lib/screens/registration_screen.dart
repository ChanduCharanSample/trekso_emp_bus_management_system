import 'package:flutter/material.dart';

import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/utils/validators.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/custom_text_field.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';

/// Registration form for the Day 10 authentication flow.
///
/// The backend does not expose a registration endpoint, so submission is
/// deliberately local-only and never claims that an account was created.
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  String? _statusMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleLocalSubmit() async {
    if (_isSubmitting) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _statusMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    // No /api/v1/register endpoint exists in the backend. This short local
    // delay only exposes the loading state; no network request is sent.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
      _statusMessage =
          'Server-side registration is not available in the backend yet. Your details passed local validation, but no account was created and no request was sent.';
    });
  }

  void _goToLogin() {
    if (_isSubmitting) {
      return;
    }

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(authService: widget.authService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'Create an account',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Employee self-registration only. Admin and Driver roles cannot be selected here.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        const MessageBanner(
                          type: MessageBannerType.warning,
                          message:
                              'Server-side registration is unavailable. This form only validates your details locally and does not create an account.',
                        ),
                        const SizedBox(height: 20),
                        CustomTextField(
                          label: 'Full Name',
                          hint: 'Enter your full name',
                          prefixIcon: Icons.person_outline,
                          controller: _fullNameController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          validator: Validators.fullName,
                          enabled: !_isSubmitting,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Email',
                          hint: 'name@example.com',
                          prefixIcon: Icons.email_outlined,
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: Validators.email,
                          enabled: !_isSubmitting,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Password',
                          hint: 'Minimum 8 characters',
                          prefixIcon: Icons.lock_outline,
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          validator: Validators.password,
                          enabled: !_isSubmitting,
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: _isSubmitting
                                ? null
                                : () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          label: 'Confirm Password',
                          hint: 'Re-enter your password',
                          prefixIcon: Icons.lock_reset_outlined,
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          textInputAction: TextInputAction.done,
                          validator: (String? value) =>
                              Validators.confirmPassword(
                                value,
                                _passwordController.text,
                              ),
                          enabled: !_isSubmitting,
                          onFieldSubmitted: (_) => _handleLocalSubmit(),
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirmPassword
                                ? 'Show confirm password'
                                : 'Hide confirm password',
                            onPressed: _isSubmitting
                                ? null
                                : () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                          !_obscureConfirmPassword;
                                    });
                                  },
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        if (_statusMessage != null) ...<Widget>[
                          const SizedBox(height: 16),
                          MessageBanner(
                            type: MessageBannerType.info,
                            message: _statusMessage!,
                          ),
                        ],
                        const SizedBox(height: 24),
                        CustomButton(
                          text: 'Validate Registration',
                          isLoading: _isSubmitting,
                          onPressed: _handleLocalSubmit,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _isSubmitting ? null : _goToLogin,
                          child: const Text('Already have an account? Login'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
