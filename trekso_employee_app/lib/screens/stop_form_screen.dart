import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/custom_text_field.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/route_ui.dart';

/// Add or edit a stop on a route, including sequence and pickup/drop flags.
class StopFormScreen extends StatefulWidget {
  const StopFormScreen({
    super.key,
    required this.authService,
    required this.routeId,
    required this.nextOrder,
    required this.totalStops,
    this.stop,
  });

  final AuthService authService;
  final int routeId;
  final int nextOrder;
  final int totalStops;
  final RouteStop? stop;

  @override
  State<StopFormScreen> createState() => _StopFormScreenState();
}

class _StopFormScreenState extends State<StopFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _stopName;
  late final TextEditingController _address;
  late final TextEditingController _stopOrder;
  late bool _isPickupPoint;
  late bool _isDropPoint;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.stop != null;

  @override
  void initState() {
    super.initState();
    final RouteStop? stop = widget.stop;
    _stopName = TextEditingController(text: stop?.stopName ?? '');
    _address = TextEditingController(text: stop?.address ?? '');
    _stopOrder = TextEditingController(
      text: (stop?.stopOrder ?? widget.nextOrder).toString(),
    );
    _isPickupPoint = stop?.isPickupPoint ?? true;
    _isDropPoint = stop?.isDropPoint ?? true;
  }

  @override
  void dispose() {
    _stopName.dispose();
    _address.dispose();
    _stopOrder.dispose();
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

  String? _validateStopOrder(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Stop order is required.';
    final int? parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1) {
      return 'Stop order must be a whole number of at least 1.';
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

    final Map<String, dynamic> payload = <String, dynamic>{
      'stop_name': _stopName.text.trim(),
      'address': _address.text.trim(),
      'stop_order': int.parse(_stopOrder.text.trim()),
      'is_pickup_point': _isPickupPoint,
      'is_drop_point': _isDropPoint,
    };

    try {
      final RouteStop saved = _isEdit
          ? await widget.authService.updateRouteStop(
              widget.routeId,
              widget.stop!.id,
              payload,
            )
          : await widget.authService.addRouteStop(widget.routeId, payload);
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
        _error = 'Unable to save the stop right now. Please try again.';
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
    final String orderHint = _isEdit
        ? 'Enter a position between 1 and ${widget.totalStops}. Other stops will be re-sequenced.'
        : 'The next sequential position is ${widget.nextOrder}. Stops are kept in contiguous order.';

    return TreksoPageScaffold(
      title: _isEdit ? 'Edit Stop' : 'Add Stop',
      body: TreksoScrollView(
        maxWidth: 700,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              RouteSectionHeading(
                title: _isEdit ? 'Update Stop Details' : 'Add Stop to Route',
                subtitle:
                    'Set the stop name, address, sequence and pickup/drop availability.',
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
                            Icons.signpost_outlined,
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
                                'Stop details',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Existing stops with the same name are reused on this route.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    CustomTextField(
                      key: const Key('stop_name_field'),
                      controller: _stopName,
                      enabled: !_saving,
                      label: 'Stop Name *',
                      hint: 'e.g. Miyapur Metro Station',
                      prefixIcon: Icons.place_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateRequiredText(
                        value,
                        fieldName: 'Stop name',
                        maxLength: 150,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('stop_address_field'),
                      controller: _address,
                      enabled: !_saving,
                      label: 'Address *',
                      hint: 'e.g. Miyapur Main Road, Hyderabad',
                      prefixIcon: Icons.location_on_outlined,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (String? value) => _validateRequiredText(
                        value,
                        fieldName: 'Address',
                        maxLength: 255,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      key: const Key('stop_order_field'),
                      controller: _stopOrder,
                      enabled: !_saving,
                      label: 'Stop Order *',
                      hint: 'e.g. ${widget.nextOrder}',
                      prefixIcon: Icons.format_list_numbered_rounded,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      validator: _validateStopOrder,
                    ),
                    const SizedBox(height: 8),
                    Text(orderHint, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      key: const Key('stop_pickup_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available for pickup'),
                      subtitle: const Text(
                        'Employees can select this stop as their boarding point.',
                      ),
                      value: _isPickupPoint,
                      onChanged: _saving
                          ? null
                          : (bool value) {
                              setState(() {
                                _isPickupPoint = value;
                              });
                            },
                    ),
                    SwitchListTile(
                      key: const Key('stop_drop_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Available for drop-off'),
                      subtitle: const Text(
                        'Employees can select this stop as their drop point.',
                      ),
                      value: _isDropPoint,
                      onChanged: _saving
                          ? null
                          : (bool value) {
                              setState(() {
                                _isDropPoint = value;
                              });
                            },
                    ),
                    const SizedBox(height: 8),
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
                            'Turn off both options to keep the stop on the route without offering it for new pickups or drop-offs.',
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
                key: const Key('save_stop_button'),
                text: _isEdit ? 'Save Changes' : 'Add Stop',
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
