import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus.dart';
import 'package:trekso_employee_app/models/driver.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

/// Admin screen for assigning, changing and removing bus driver assignments.
class DriverAssignmentScreen extends StatefulWidget {
  const DriverAssignmentScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<DriverAssignmentScreen> createState() => _DriverAssignmentScreenState();
}

class _DriverAssignmentScreenState extends State<DriverAssignmentScreen> {
  List<Bus> _buses = const <Bus>[];
  List<Driver> _drivers = const <Driver>[];
  int? _selectedBusId;
  int? _selectedDriverId;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _message;
  MessageBannerType _messageType = MessageBannerType.success;

  List<Bus> get _activeBuses =>
      _buses.where((Bus bus) => bus.isActive).toList(growable: false);

  List<Driver> get _availableDrivers => _drivers
      .where(
        (Driver driver) => driver.isAvailable && driver.assignedBus == null,
      )
      .toList(growable: false);

  Bus? get _selectedBus {
    final int? id = _selectedBusId;
    if (id == null) return null;
    for (final Bus bus in _buses) {
      if (bus.id == id && bus.isActive) return bus;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final List<dynamic> results = await Future.wait<dynamic>(
        <Future<dynamic>>[
          widget.authService.fetchBuses(),
          widget.authService.fetchDrivers(),
        ],
      );
      if (!mounted) return;
      final List<Bus> buses = results[0] as List<Bus>;
      final List<Driver> drivers = results[1] as List<Driver>;
      final List<Bus> active = buses
          .where((Bus bus) => bus.isActive)
          .toList(growable: false);
      final List<Driver> available = drivers
          .where(
            (Driver driver) => driver.isAvailable && driver.assignedBus == null,
          )
          .toList(growable: false);

      int? selectedBusId = _selectedBusId;
      if (selectedBusId != null &&
          !active.any((Bus bus) => bus.id == selectedBusId)) {
        selectedBusId = null;
      }
      int? selectedDriverId = _selectedDriverId;
      if (selectedDriverId != null &&
          !available.any((Driver driver) => driver.id == selectedDriverId)) {
        selectedDriverId = null;
      }

      setState(() {
        _buses = buses;
        _drivers = drivers;
        _selectedBusId = selectedBusId;
        _selectedDriverId = selectedDriverId;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      if (showSpinner) {
        setState(() {
          _loading = false;
          _error = exception.userMessage;
        });
      } else {
        _showMessage(exception.userMessage, MessageBannerType.error);
      }
    } catch (_) {
      if (!mounted) return;
      const String message =
          'Unable to load fleet assignment data right now. Please try again.';
      if (showSpinner) {
        setState(() {
          _loading = false;
          _error = message;
        });
      } else {
        _showMessage(message, MessageBannerType.error);
      }
    }
  }

  void _showMessage(String message, MessageBannerType type) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _messageType = type;
    });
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

  Future<void> _assignDriver() async {
    final Bus? bus = _selectedBus;
    final int? driverId = _selectedDriverId;
    if (_busy || bus == null || driverId == null) return;

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final bool changing = bus.assignedDriver != null;
      await widget.authService.assignDriver(bus.id, driverId);
      if (!mounted) return;
      _showMessage(
        changing
            ? 'Driver changed for bus ${bus.busNumber}. The previous driver is now Available.'
            : 'Driver assigned to bus ${bus.busNumber}.',
        MessageBannerType.success,
      );
      setState(() {
        _selectedDriverId = null;
      });
      await _loadData(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to assign the driver. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _removeAssignment() async {
    final Bus? bus = _selectedBus;
    if (_busy || bus == null || bus.assignedDriver == null) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Remove driver assignment?'),
        content: Text(
          '${bus.assignedDriver!.displayName} will be removed from ${bus.busNumber} and marked Available.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.authService.unassignDriver(bus.id);
      if (!mounted) return;
      _showMessage(
        'Driver assignment removed from bus ${bus.busNumber}.',
        MessageBannerType.success,
      );
      setState(() {
        _selectedDriverId = null;
      });
      await _loadData(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to remove the driver assignment. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Assignment'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh assignment data',
            onPressed: _loading ? null : () => _loadData(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading fleet assignment...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MessageBanner(type: MessageBannerType.error, message: _error!),
                const SizedBox(height: 16),
                CustomButton(text: 'Retry', onPressed: () => _loadData()),
              ],
            ),
          ),
        ),
      );
    }

    final ThemeData theme = Theme.of(context);
    final List<Bus> activeBuses = _activeBuses;
    final List<Driver> availableDrivers = _availableDrivers;
    final Bus? selectedBus = _selectedBus;
    final int? selectedBusId = selectedBus?.id;
    final int? selectedDriverId =
        _selectedDriverId != null &&
            availableDrivers.any(
              (Driver driver) => driver.id == _selectedDriverId,
            )
        ? _selectedDriverId
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SectionHeading(
                title: 'Driver Assignment',
                subtitle:
                    'Assign an available driver to an active bus, change the current driver or remove an assignment.',
              ),
              const MessageBanner(
                type: MessageBannerType.info,
                message:
                    'Only active buses can receive assignments and only available drivers can be assigned. Trips are never modified by assignment changes.',
              ),
              if (_message != null) ...<Widget>[
                const SizedBox(height: 12),
                MessageBanner(type: _messageType, message: _message!),
              ],
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Select Active Bus',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 12),
                      if (activeBuses.isEmpty)
                        const MessageBanner(
                          type: MessageBannerType.warning,
                          message:
                              'No active buses are available for assignment. Add a bus or set an existing bus to Active first.',
                        )
                      else
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Bus',
                            prefixIcon: Icon(Icons.directions_bus_outlined),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              key: const Key('assignment_bus_dropdown'),
                              isExpanded: true,
                              value: selectedBusId,
                              hint: const Text('Choose an active bus'),
                              items: activeBuses
                                  .map(
                                    (Bus bus) => DropdownMenuItem<int>(
                                      value: bus.id,
                                      child: Text(
                                        '${bus.busNumber} - ${bus.displayName} (${bus.capacity} seats)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _busy
                                  ? null
                                  : (int? value) {
                                      setState(() {
                                        _selectedBusId = value;
                                        _selectedDriverId = null;
                                        _message = null;
                                      });
                                    },
                            ),
                          ),
                        ),
                      if (selectedBus != null) ...<Widget>[
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 16),
                        Text(
                          'Current Assignment',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 12),
                        DetailRow(
                          icon: Icons.confirmation_number_outlined,
                          label: 'Bus',
                          value:
                              '${selectedBus.busNumber} (${selectedBus.status})',
                        ),
                        const Divider(height: 20),
                        DetailRow(
                          icon: Icons.event_seat_outlined,
                          label: 'Capacity',
                          value: '${selectedBus.capacity} seats',
                        ),
                        const Divider(height: 20),
                        DetailRow(
                          icon: Icons.person_pin_circle_outlined,
                          label: 'Assigned driver',
                          value: selectedBus.assignedDriver == null
                              ? 'Not assigned'
                              : '${selectedBus.assignedDriver!.displayName} (${selectedBus.assignedDriver!.driverCode})',
                        ),
                        if (selectedBus.assignedDriver != null) ...<Widget>[
                          const SizedBox(height: 12),
                          CustomButton(
                            key: const Key('remove_assignment_button'),
                            text: 'Remove Assignment',
                            isLoading: false,
                            onPressed: _busy ? null : _removeAssignment,
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text('Assign Driver', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 12),
                      if (selectedBus == null)
                        Text(
                          'Select an active bus above to assign or change its driver.',
                          style: theme.textTheme.bodyMedium,
                        )
                      else ...<Widget>[
                        if (selectedBus.assignedDriver != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Selecting another available driver will replace ${selectedBus.assignedDriver!.displayName} and make them Available again.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        if (availableDrivers.isEmpty)
                          const MessageBanner(
                            type: MessageBannerType.warning,
                            message:
                                'No available drivers found. Add a driver or set an existing driver to Available.',
                          )
                        else
                          InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Available Driver',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                key: const Key('assignment_driver_dropdown'),
                                isExpanded: true,
                                value: selectedDriverId,
                                hint: const Text('Choose an available driver'),
                                items: availableDrivers
                                    .map(
                                      (Driver driver) => DropdownMenuItem<int>(
                                        value: driver.id,
                                        child: Text(
                                          '${driver.displayName} (${driver.driverCode})',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _busy
                                    ? null
                                    : (int? value) {
                                        setState(() {
                                          _selectedDriverId = value;
                                          _message = null;
                                        });
                                      },
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        CustomButton(
                          key: const Key('assign_driver_button'),
                          text: selectedBus.assignedDriver == null
                              ? 'Assign Driver'
                              : 'Change Driver',
                          isLoading: _busy,
                          onPressed:
                              selectedDriverId == null ||
                                  availableDrivers.isEmpty
                              ? null
                              : _assignDriver,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeading(
                title: 'Available Drivers',
                subtitle: 'Drivers currently ready for assignment',
              ),
              if (availableDrivers.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No drivers are currently available.'),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: availableDrivers
                        .map(
                          (Driver driver) => ListTile(
                            leading: const Icon(
                              Icons.person_pin_circle_outlined,
                            ),
                            title: Text(
                              driver.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${driver.driverCode} • ${driver.licenseNumber}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
