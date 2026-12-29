import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/employee_profile.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';

class EditEmployeeProfileScreen extends StatefulWidget {
  const EditEmployeeProfileScreen({
    super.key,
    required this.profile,
    required this.authService,
    required this.onSessionExpired,
  });

  final EmployeeProfile profile;
  final AuthService authService;
  final Future<void> Function() onSessionExpired;

  @override
  State<EditEmployeeProfileScreen> createState() =>
      _EditEmployeeProfileScreenState();
}

class _EditEmployeeProfileScreenState extends State<EditEmployeeProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _phone;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(text: widget.profile.phone ?? '');
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final String phone = (value ?? '').trim();
    if (phone.isEmpty) return null;
    if (phone.length > 20 ||
        !RegExp(r'^[+]?[0-9][0-9 ()-]*$').hasMatch(phone)) {
      return 'Enter a valid phone number of up to 20 characters.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final String phone = _phone.text.trim();
      final EmployeeProfile profile = await widget.authService
          .updateEmployeePhone(phone.isEmpty ? null : phone);
      if (!mounted) return;
      Navigator.of(context).pop(profile);
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.isUnauthorized) {
        await widget.onSessionExpired();
        return;
      }
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.statusCode == 404
                  ? 'No employee profile is linked to this account.'
                  : error.userMessage
            : 'Unable to update your profile. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Phone')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (_error != null) ...<Widget>[
                      MessageBanner(
                        type: MessageBannerType.error,
                        message: _error!,
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _phone,
                      enabled: !_saving,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      maxLength: 20,
                      decoration: const InputDecoration(
                        labelText: 'Phone number',
                        hintText: '+91 9000000000',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: _validate,
                      onFieldSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 16),
                    CustomButton(
                      text: 'Save changes',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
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
}
