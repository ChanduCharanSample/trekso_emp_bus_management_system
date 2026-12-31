import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/custom_text_field.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/route_ui.dart';

/// Add or edit a route using the admin route APIs.
class RouteFormScreen extends StatefulWidget {
  const RouteFormScreen({super.key, required this.authService, this.route});

  final AuthService authService;
  final BusRoute? route;

  @override
  State<RouteFormScreen> createState() => _RouteFormScreenState();
}

class _RouteFormScreenState extends State<RouteFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _routeName;
  late final TextEditingController _routeCode;
  late final TextEditingController _startLocation;
  late final TextEditingController _endLocation;
  late final TextEditingController _description;
  late final TextEditingController _estimatedDuration;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.route != null;

  @override
  void initState() {
    super.initState();
    final BusRoute? route = widget.route;
    _routeName = TextEditingController(text: route?.routeName ?? '');
    _routeCode = TextEditingController(text: route?.routeCode ?? '');
    _startLocation = TextEditingController(text: route?.startLocation ?? '');
    _endLocation = TextEditingController(text: route?.endLocation ?? '');
    _description = TextEditingController(text: route?.description ?? '');
    _estimatedDuration = TextEditingController(
      text: route?.estimatedDuration?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _routeName.dispose();
    _routeCode.dispose();
    _startLocation.dispose();
    _endLocation.dispose();
    _description.dispose();
    _estimatedDuration.dispose();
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

  String? _validateRouteCode(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Route code is required.';
    if (trimmed.length > 50) {
      return 'Route code must be 50 characters or fewer.';
    }
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]*$').hasMatch(trimmed)) {
      return 'Route code may contain only letters, numbers, hyphens and underscores.';
    }
    return null;
  }

  String? _validateDuration(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    final int? parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1 || parsed > 10000) {
      return 'Estimated duration must be a whole number between 1 and 10000.';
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

    final String description = _description.text.trim();
    final String duration = _estimatedDuration.text.trim();
    final Map<String, dynamic> payload = <String, dynamic>{
      'route_name': _routeName.text.trim(),
      'route_code': _routeCode.text.trim().toUpperCase(),
      'start_location': _startLocation.text.trim(),
      'end_location': _endLocation.text.trim(),
      'description': description.isEmpty ? null : description,
      'estimated_duration': duration.isEmpty ? null : int.parse(duration),
    };

    try {
      final BusRoute saved = _isEdit
          ? await widget.authService.updateRoute(widget.route!.id, payload)
          : await widget.authService.createRoute(payload);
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
        _error = 'Unable to save the route right now. Please try again.';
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
    final ThemeData theme = Theme.of(context);

    return TreksoPageScaffold(
      title: _isEdit ? 'Edit Route' : 'Add Route',
      body: TreksoScrollView(
        maxWidth: 700,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              RouteSectionHeading(
                title: _isEdit ? 'Update Route Details' : 'Create New Route',
                subtitle:
                    'Fields marked as required must be completed before saving.',
              ),
              if (_error != null) ...<Widget>[
                MessageBanner(type: MessageBannerType.error, message: _error!),
                const SizedBox(height: 16),
              ],
              TreksoCard(
                padding: const EdgeInsets.all(22),
                borderRadius: TreksoRadius.xl,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: TreksoColors.ink,
                            borderRadius: BorderRadius.circular(
                              TreksoRadius.md,
                            ),
                          ),
                          child: const Icon(
                            Icons.route_outlined,
                            color: TreksoColors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Route details',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Define the route code, starting point and destination.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    CustomTextField(
                      key: const Key('route_name_field'),
                      controller: _routeName,
                      enabled: !_saving,
                      label: 'Route Name *',
                      hint: 'e.g. Hyderabad to Vijayawada Express',
                      prefixIcon: Icons.route_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateRequiredText(
                        value,
                        fieldName: 'Route name',
                        maxLength: 100,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('route_code_field'),
                      controller: _routeCode,
                      enabled: !_saving,
                      label: 'Route Code *',
                      hint: 'e.g. RT-HYD-VJA',
                      prefixIcon: Icons.qr_code_2_outlined,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      validator: _validateRouteCode,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('route_start_field'),
                      controller: _startLocation,
                      enabled: !_saving,
                      label: 'Starting Point *',
                      hint: 'e.g. Hyderabad',
                      prefixIcon: Icons.trip_origin_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateRequiredText(
                        value,
                        fieldName: 'Starting point',
                        maxLength: 150,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('route_end_field'),
                      controller: _endLocation,
                      enabled: !_saving,
                      label: 'Destination *',
                      hint: 'e.g. Vijayawada',
                      prefixIcon: Icons.location_on_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateRequiredText(
                        value,
                        fieldName: 'Destination',
                        maxLength: 150,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('route_description_field'),
                      controller: _description,
                      enabled: !_saving,
                      label: 'Description',
                      hint: 'Optional notes about this route',
                      prefixIcon: Icons.notes_outlined,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.newline,
                      maxLines: 3,
                      minLines: 2,
                      validator: (String? value) => _validateOptionalText(
                        value,
                        fieldName: 'Description',
                        maxLength: 1000,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('route_duration_field'),
                      controller: _estimatedDuration,
                      enabled: !_saving,
                      label: 'Estimated Duration (minutes)',
                      hint: 'e.g. 180',
                      prefixIcon: Icons.timer_outlined,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _save(),
                      validator: _validateDuration,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: TreksoColors.textMuted,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'New routes start as Active. Use the route list or details screen to activate or deactivate a route.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              CustomButton(
                key: const Key('save_route_button'),
                text: _isEdit ? 'Save Changes' : 'Create Route',
                leadingIcon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _save,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
