import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/custom_text_field.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

/// Add or edit a bus using the admin fleet API.
class BusFormScreen extends StatefulWidget {
  const BusFormScreen({super.key, required this.authService, this.bus});

  final AuthService authService;
  final Bus? bus;

  @override
  State<BusFormScreen> createState() => _BusFormScreenState();
}

class _BusFormScreenState extends State<BusFormScreen> {
  static const List<String> _statuses = <String>[
    'Active',
    'Maintenance',
    'Inactive',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _busNumber;
  late final TextEditingController _busName;
  late final TextEditingController _capacity;
  late final TextEditingController _busType;
  late String _status;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.bus != null;

  @override
  void initState() {
    super.initState();
    final Bus? bus = widget.bus;
    _busNumber = TextEditingController(text: bus?.busNumber ?? '');
    _busName = TextEditingController(text: bus?.busName ?? '');
    _capacity = TextEditingController(
      text: bus == null ? '' : bus.capacity.toString(),
    );
    _busType = TextEditingController(text: bus?.busType ?? '');
    _status = _statuses.contains(bus?.status) ? bus!.status : 'Active';
  }

  @override
  void dispose() {
    _busNumber.dispose();
    _busName.dispose();
    _capacity.dispose();
    _busType.dispose();
    super.dispose();
  }

  String? _validateRequiredText(
    String? value, {
    required String fieldName,
    required int maxLength,
  }) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return '$fieldName is required.';
    if (trimmed.length > maxLength) {
      return '$fieldName must be $maxLength characters or fewer.';
    }
    return null;
  }

  String? _validateOptionalText(
    String? value, {
    required String fieldName,
    required int maxLength,
  }) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.length > maxLength) {
      return '$fieldName must be $maxLength characters or fewer.';
    }
    return null;
  }

  String? _validateCapacity(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Capacity is required.';
    final int? parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1) {
      return 'Capacity must be a whole number of at least 1.';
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

    final String busName = _busName.text.trim();
    final String busType = _busType.text.trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'bus_number': _busNumber.text.trim(),
      'bus_name': busName.isEmpty ? null : busName,
      'capacity': int.parse(_capacity.text.trim()),
      'bus_type': busType.isEmpty ? null : busType,
      'status': _status,
    };

    try {
      final Bus saved = _isEdit
          ? await widget.authService.updateBus(widget.bus!.id, payload)
          : await widget.authService.createBus(payload);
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
        _error = 'Unable to save the bus right now. Please try again.';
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
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Bus' : 'Add Bus')),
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
                          ? 'Update Bus Details'
                          : 'Register New Bus',
                      subtitle:
                          'Fields marked as required must be completed before saving.',
                    ),
                    if (_error != null) ...<Widget>[
                      MessageBanner(
                        type: MessageBannerType.error,
                        message: _error!,
                      ),
                      const SizedBox(height: 16),
                    ],
                    CustomTextField(
                      key: const Key('bus_number_field'),
                      controller: _busNumber,
                      enabled: !_saving,
                      label: 'Bus Number *',
                      hint: 'e.g. TS-12-AB-1234',
                      prefixIcon: Icons.confirmation_number_outlined,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateRequiredText(
                        value,
                        fieldName: 'Bus number',
                        maxLength: 50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('bus_name_field'),
                      controller: _busName,
                      enabled: !_saving,
                      label: 'Bus Name',
                      hint: 'e.g. Trekso Express',
                      prefixIcon: Icons.directions_bus_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateOptionalText(
                        value,
                        fieldName: 'Bus name',
                        maxLength: 100,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('bus_capacity_field'),
                      controller: _capacity,
                      enabled: !_saving,
                      label: 'Capacity *',
                      hint: 'e.g. 40',
                      prefixIcon: Icons.event_seat_outlined,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      validator: _validateCapacity,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('bus_type_field'),
                      controller: _busType,
                      enabled: !_saving,
                      label: 'Bus Type',
                      hint: 'e.g. AC Seater',
                      prefixIcon: Icons.category_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateOptionalText(
                        value,
                        fieldName: 'Bus type',
                        maxLength: 50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: const Key('bus_status_dropdown'),
                      initialValue: _status,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                      items: _statuses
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
                      'Active buses can receive a driver assignment. Setting a bus to Maintenance or Inactive removes any current assignment.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    CustomButton(
                      key: const Key('save_bus_button'),
                      text: _isEdit ? 'Save Changes' : 'Create Bus',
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
