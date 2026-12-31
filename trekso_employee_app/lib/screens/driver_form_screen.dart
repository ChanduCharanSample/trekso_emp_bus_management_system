import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus.dart';
import 'package:trekso_employee_app/models/driver.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/utils/validators.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/custom_text_field.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

/// Add or edit a driver profile using the admin fleet API.
class DriverFormScreen extends StatefulWidget {
  const DriverFormScreen({super.key, required this.authService, this.driver});

  final AuthService authService;
  final Driver? driver;

  @override
  State<DriverFormScreen> createState() => _DriverFormScreenState();
}

class _DriverFormScreenState extends State<DriverFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _driverCode;
  late final TextEditingController _licenseNumber;
  late final TextEditingController _licenseExpiry;
  late final TextEditingController _experienceYears;
  late final TextEditingController _userId;
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _password;
  late final TextEditingController _phone;

  late String _status;
  late List<String> _statusOptions;
  String _userStatus = 'Active';
  bool _createNewUser = true;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.driver != null;

  @override
  void initState() {
    super.initState();
    final Driver? driver = widget.driver;
    _driverCode = TextEditingController(text: driver?.driverCode ?? '');
    _licenseNumber = TextEditingController(text: driver?.licenseNumber ?? '');
    _licenseExpiry = TextEditingController(text: driver?.licenseExpiry ?? '');
    _experienceYears = TextEditingController(
      text: driver?.experienceYears?.toString() ?? '',
    );
    _userId = TextEditingController();
    _name = TextEditingController();
    _email = TextEditingController();
    _password = TextEditingController();
    _phone = TextEditingController();

    final List<String> baseOptions = <String>[
      'Available',
      'On Trip',
      'Leave',
      'Inactive',
    ];
    if (_isEdit) {
      final String current = driver!.availabilityStatus;
      if (current == 'Assigned' || !baseOptions.contains(current)) {
        _statusOptions = <String>[...baseOptions, current];
      } else {
        _statusOptions = baseOptions;
      }
      _status = current;
      _createNewUser = false;
    } else {
      _statusOptions = baseOptions;
      _status = 'Available';
    }
  }

  @override
  void dispose() {
    _driverCode.dispose();
    _licenseNumber.dispose();
    _licenseExpiry.dispose();
    _experienceYears.dispose();
    _userId.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String fieldName, int maxLength) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return '$fieldName is required.';
    if (trimmed.length > maxLength) {
      return '$fieldName must be $maxLength characters or fewer.';
    }
    return null;
  }

  String? _validateLicenseExpiry(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    final RegExpMatch? match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})$',
    ).firstMatch(trimmed);
    if (match == null) {
      return 'Enter the expiry date as YYYY-MM-DD.';
    }
    final int? year = int.tryParse(match.group(1)!);
    final int? month = int.tryParse(match.group(2)!);
    final int? day = int.tryParse(match.group(3)!);
    if (year == null || month == null || day == null) {
      return 'Enter a valid expiry date.';
    }
    final DateTime parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return 'Enter a valid expiry date.';
    }
    return null;
  }

  String? _validateExperience(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    final int? parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0 || parsed > 60) {
      return 'Experience must be a whole number between 0 and 60.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.length > 20 ||
        !RegExp(r'^[+]?[0-9][0-9 ()-]*$').hasMatch(trimmed)) {
      return 'Enter a valid phone number of up to 20 characters.';
    }
    return null;
  }

  String? _validateUserId(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'User ID is required.';
    final int? parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1) {
      return 'Enter a valid positive user ID.';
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

    final String expiry = _licenseExpiry.text.trim();
    final String experience = _experienceYears.text.trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'driver_code': _driverCode.text.trim(),
      'license_number': _licenseNumber.text.trim(),
      'license_expiry': expiry.isEmpty ? null : expiry,
      'experience_years': experience.isEmpty ? null : int.parse(experience),
      'availability_status': _status,
    };

    if (!_isEdit) {
      if (_createNewUser) {
        final String phone = _phone.text.trim();
        payload.addAll(<String, dynamic>{
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          'password': _password.text,
          'phone': phone.isEmpty ? null : phone,
          'status': _userStatus,
        });
      } else {
        payload['user_id'] = int.parse(_userId.text.trim());
      }
    }

    try {
      final Driver saved = _isEdit
          ? await widget.authService.updateDriver(widget.driver!.id, payload)
          : await widget.authService.createDriver(payload);
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      setState(() {
        _saving = false;
        _error = exception.userMessage;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Unable to save the driver right now. Please try again.';
      });
    }
  }

  Future<void> _sessionExpired() async {
    await widget.authService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginScreen(
          authService: widget.authService,
          notice: 'Your session has expired. Please log in again.',
        ),
      ),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Driver? driver = widget.driver;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Driver' : 'Add Driver')),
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
                    SectionHeading(
                      title: _isEdit
                          ? 'Update Driver Profile'
                          : 'Register New Driver',
                      subtitle: _isEdit
                          ? 'Linked account credentials and roles are managed separately.'
                          : 'Create a new login account or link an existing user.',
                    ),
                    if (_error != null) ...<Widget>[
                      MessageBanner(
                        type: MessageBannerType.error,
                        message: _error!,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_isEdit && driver != null) ...<Widget>[
                      _buildLinkedUserCard(context, driver),
                      const SizedBox(height: 20),
                    ],
                    if (!_isEdit) ...<Widget>[
                      SwitchListTile(
                        key: const Key('driver_account_mode_switch'),
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Create a new user account'),
                        subtitle: Text(
                          _createNewUser
                              ? 'A new user with the Driver role will be created with this profile.'
                              : 'Link this driver profile to an existing user ID.',
                        ),
                        value: _createNewUser,
                        onChanged: _saving
                            ? null
                            : (bool value) {
                                setState(() {
                                  _createNewUser = value;
                                  _error = null;
                                });
                              },
                      ),
                      const SizedBox(height: 8),
                      if (_createNewUser) ...<Widget>[
                        CustomTextField(
                          key: const Key('driver_name_field'),
                          controller: _name,
                          enabled: !_saving,
                          label: 'Full Name *',
                          hint: 'e.g. Arjun Kumar',
                          prefixIcon: Icons.person_outline,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          validator: (String? value) =>
                              _validateRequired(value, 'Full name', 100),
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          key: const Key('driver_email_field'),
                          controller: _email,
                          enabled: !_saving,
                          label: 'Email *',
                          hint: 'e.g. driver@example.com',
                          prefixIcon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          key: const Key('driver_password_field'),
                          controller: _password,
                          enabled: !_saving,
                          label: 'Password *',
                          hint: 'At least 8 characters',
                          prefixIcon: Icons.lock_outline,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          validator: Validators.password,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          key: const Key('driver_phone_field'),
                          controller: _phone,
                          enabled: !_saving,
                          label: 'Phone',
                          hint: '+91 9000000000',
                          prefixIcon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: _validatePhone,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: const Key('driver_user_status_dropdown'),
                          initialValue: _userStatus,
                          decoration: const InputDecoration(
                            labelText: 'User Account Status',
                            prefixIcon: Icon(Icons.verified_user_outlined),
                          ),
                          items: const <String>['Active', 'Inactive']
                              .map(
                                (String status) => DropdownMenuItem<String>(
                                  value: status,
                                  child: Text(status),
                                ),
                              )
                              .toList(),
                          onChanged: _saving
                              ? null
                              : (String? value) {
                                  if (value != null) {
                                    setState(() {
                                      _userStatus = value;
                                    });
                                  }
                                },
                        ),
                      ] else ...<Widget>[
                        CustomTextField(
                          key: const Key('driver_user_id_field'),
                          controller: _userId,
                          enabled: !_saving,
                          label: 'Existing User ID *',
                          hint: 'e.g. 12',
                          prefixIcon: Icons.badge_outlined,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          validator: _validateUserId,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Existing account details and roles are not modified.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                    const SectionHeading(
                      title: 'Driver Details',
                      subtitle: 'Licence and availability information',
                    ),
                    CustomTextField(
                      key: const Key('driver_code_field'),
                      controller: _driverCode,
                      enabled: !_saving,
                      label: 'Driver Code *',
                      hint: 'e.g. DRV-001',
                      prefixIcon: Icons.pin_outlined,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) =>
                          _validateRequired(value, 'Driver code', 50),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('driver_license_field'),
                      controller: _licenseNumber,
                      enabled: !_saving,
                      label: 'Licence Number *',
                      hint: 'e.g. DL-1420110012345',
                      prefixIcon: Icons.credit_card_outlined,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) =>
                          _validateRequired(value, 'Licence number', 100),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('driver_expiry_field'),
                      controller: _licenseExpiry,
                      enabled: !_saving,
                      label: 'Licence Expiry',
                      hint: 'YYYY-MM-DD',
                      prefixIcon: Icons.event_outlined,
                      keyboardType: TextInputType.datetime,
                      textInputAction: TextInputAction.next,
                      validator: _validateLicenseExpiry,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('driver_experience_field'),
                      controller: _experienceYears,
                      enabled: !_saving,
                      label: 'Experience (years)',
                      hint: 'e.g. 5',
                      prefixIcon: Icons.timeline_outlined,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      validator: _validateExperience,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: const Key('driver_status_dropdown'),
                      initialValue: _status,
                      decoration: const InputDecoration(
                        labelText: 'Availability Status',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                      items: _statusOptions
                          .map(
                            (String status) => DropdownMenuItem<String>(
                              value: status,
                              child: Text(status),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (String? value) {
                              if (value != null) {
                                setState(() {
                                  _status = value;
                                });
                              }
                            },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isEdit && driver?.isAssigned == true
                          ? 'This driver is assigned to a bus. Choosing another status removes that assignment. Assigned status is controlled by bus assignment.'
                          : 'Availability status can be set manually; Assigned is managed by the driver assignment screen.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    CustomButton(
                      key: const Key('save_driver_button'),
                      text: _isEdit ? 'Save Changes' : 'Create Driver',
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

  Widget _buildLinkedUserCard(BuildContext context, Driver driver) {
    final DriverUserSummary? user = driver.user;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Linked User Account (read-only)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            DetailRow(
              icon: Icons.person_outline,
              label: 'Name',
              value: user?.name ?? 'Not available',
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: user?.email ?? 'Not available',
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: user?.phone ?? 'Not provided',
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.verified_user_outlined,
              label: 'Account status',
              value: user?.status ?? 'Not provided',
            ),
          ],
        ),
      ),
    );
  }
}
