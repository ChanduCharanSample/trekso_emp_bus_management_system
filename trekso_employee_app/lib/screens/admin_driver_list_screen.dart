import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus.dart';
import 'package:trekso_employee_app/models/driver.dart';
import 'package:trekso_employee_app/screens/driver_form_screen.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

/// Admin screen for listing, adding, editing, deactivating and deleting drivers.
class AdminDriverListScreen extends StatefulWidget {
  const AdminDriverListScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AdminDriverListScreen> createState() => _AdminDriverListScreenState();
}

class _AdminDriverListScreenState extends State<AdminDriverListScreen> {
  List<Driver> _drivers = const <Driver>[];
  bool _loading = true;
  int? _busyDriverId;
  String? _error;
  String? _message;
  MessageBannerType _messageType = MessageBannerType.success;

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  Future<void> _loadDrivers({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final List<Driver> drivers = await widget.authService.fetchDrivers();
      if (!mounted) return;
      setState(() {
        _drivers = drivers;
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
          'Unable to load drivers right now. Please try again.';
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

  Future<bool> _confirm({
    required String title,
    required String message,
    required String actionLabel,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _openForm([Driver? driver]) async {
    setState(() {
      _message = null;
    });
    final Driver? saved = await Navigator.of(context).push<Driver>(
      MaterialPageRoute<Driver>(
        builder: (_) =>
            DriverFormScreen(authService: widget.authService, driver: driver),
      ),
    );
    if (!mounted || saved == null) return;
    _showMessage(
      driver == null
          ? 'Driver ${saved.driverCode} created successfully.'
          : 'Driver ${saved.driverCode} updated successfully.',
      MessageBannerType.success,
    );
    await _loadDrivers(showSpinner: false);
  }

  Future<void> _toggleStatus(Driver driver) async {
    if (_busyDriverId != null) return;
    final bool deactivating = !driver.isInactive;
    final String targetStatus = deactivating ? 'Inactive' : 'Available';

    if (deactivating) {
      final bool confirmed = await _confirm(
        title: 'Deactivate driver?',
        message:
            '${driver.displayName} (${driver.driverCode}) will be marked Inactive. Any current bus assignment will be removed and the bus left unassigned.',
        actionLabel: 'Deactivate',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() {
      _busyDriverId = driver.id;
      _message = null;
    });
    try {
      await widget.authService.updateDriverStatus(driver.id, targetStatus);
      if (!mounted) return;
      _showMessage(
        targetStatus == 'Inactive'
            ? 'Driver ${driver.driverCode} was marked Inactive.'
            : 'Driver ${driver.driverCode} was marked Available.',
        MessageBannerType.success,
      );
      await _loadDrivers(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to update driver status. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyDriverId = null;
        });
      }
    }
  }

  Future<void> _deleteDriver(Driver driver) async {
    if (_busyDriverId != null) return;
    final bool confirmed = await _confirm(
      title: 'Delete driver?',
      message:
          '${driver.displayName} (${driver.driverCode}) will be permanently deleted. Drivers with trips or a bus assignment cannot be deleted. The linked user account is kept.',
      actionLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busyDriverId = driver.id;
      _message = null;
    });
    try {
      await widget.authService.deleteDriver(driver.id);
      if (!mounted) return;
      _showMessage(
        'Driver ${driver.driverCode} deleted successfully.',
        MessageBannerType.success,
      );
      await _loadDrivers(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to delete driver. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyDriverId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Management'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh drivers',
            onPressed: _loading ? null : () => _loadDrivers(),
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
            Text('Loading drivers...'),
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
                CustomButton(text: 'Retry', onPressed: () => _loadDrivers()),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadDrivers(showSpinner: false),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const SectionHeading(
                  title: 'Fleet Drivers',
                  subtitle:
                      'Maintain driver profiles, licences and availability.',
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: CustomButton(
                    key: const Key('add_driver_button'),
                    text: 'Add Driver',
                    width: 180,
                    onPressed: () => _openForm(),
                  ),
                ),
                if (_message != null) ...<Widget>[
                  const SizedBox(height: 12),
                  MessageBanner(type: _messageType, message: _message!),
                ],
                const SizedBox(height: 16),
                if (_drivers.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No drivers found. Add a driver profile to get started.',
                      ),
                    ),
                  )
                else
                  ..._drivers.map(
                    (Driver driver) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildDriverCard(context, driver),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDriverCard(BuildContext context, Driver driver) {
    final ThemeData theme = Theme.of(context);
    final DriverUserSummary? user = driver.user;
    final AssignedBus? bus = driver.assignedBus;
    final bool busy = _busyDriverId == driver.id;
    final String status = driver.availabilityStatus;
    final bool isInactive = driver.isInactive;

    return Card(
      key: ValueKey<String>('driver_card_${driver.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    driver.driverCode,
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isInactive
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    status,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isInactive
                          ? const Color(0xFFB91C1C)
                          : const Color(0xFF1D4ED8),
                    ),
                  ),
                ),
              ],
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
              icon: Icons.credit_card_outlined,
              label: 'Licence number',
              value: driver.licenseNumber,
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.event_outlined,
              label: 'Licence expiry',
              value: driver.licenseExpiry ?? 'Not provided',
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.timeline_outlined,
              label: 'Experience',
              value: driver.experienceYears == null
                  ? 'Not provided'
                  : '${driver.experienceYears} years',
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.directions_bus_outlined,
              label: 'Assigned bus',
              value: bus == null
                  ? 'Not assigned'
                  : '${bus.busNumber}${bus.busName == null ? '' : ' - ${bus.busName}'}',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                TextButton(
                  key: ValueKey<String>('edit_driver_${driver.id}'),
                  onPressed: busy ? null : () => _openForm(driver),
                  child: const Text('Edit'),
                ),
                TextButton(
                  key: ValueKey<String>('toggle_driver_${driver.id}'),
                  onPressed: busy ? null : () => _toggleStatus(driver),
                  child: Text(isInactive ? 'Activate' : 'Deactivate'),
                ),
                TextButton(
                  key: ValueKey<String>('delete_driver_${driver.id}'),
                  onPressed: busy ? null : () => _deleteDriver(driver),
                  child: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
