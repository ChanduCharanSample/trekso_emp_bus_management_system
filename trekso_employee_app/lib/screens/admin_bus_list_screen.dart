import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus.dart';
import 'package:trekso_employee_app/screens/bus_form_screen.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

/// Admin screen for listing, adding, editing, deactivating and deleting buses.
class AdminBusListScreen extends StatefulWidget {
  const AdminBusListScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AdminBusListScreen> createState() => _AdminBusListScreenState();
}

class _AdminBusListScreenState extends State<AdminBusListScreen> {
  List<Bus> _buses = const <Bus>[];
  bool _loading = true;
  int? _busyBusId;
  String? _error;
  String? _message;
  MessageBannerType _messageType = MessageBannerType.success;

  @override
  void initState() {
    super.initState();
    _loadBuses();
  }

  Future<void> _loadBuses({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final List<Bus> buses = await widget.authService.fetchBuses();
      if (!mounted) return;
      setState(() {
        _buses = buses;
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
          'Unable to load buses right now. Please try again.';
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

  Future<void> _openForm([Bus? bus]) async {
    setState(() {
      _message = null;
    });
    final Bus? saved = await Navigator.of(context).push<Bus>(
      MaterialPageRoute<Bus>(
        builder: (_) =>
            BusFormScreen(authService: widget.authService, bus: bus),
      ),
    );
    if (!mounted || saved == null) return;
    _showMessage(
      bus == null
          ? 'Bus ${saved.busNumber} created successfully.'
          : 'Bus ${saved.busNumber} updated successfully.',
      MessageBannerType.success,
    );
    await _loadBuses(showSpinner: false);
  }

  Future<void> _toggleStatus(Bus bus) async {
    if (_busyBusId != null) return;
    final bool deactivating = bus.isActive;
    final String targetStatus = deactivating ? 'Inactive' : 'Active';

    if (deactivating) {
      final bool confirmed = await _confirm(
        title: 'Deactivate bus?',
        message:
            '${bus.busNumber} will be marked Inactive. Any current driver assignment will be removed and the driver will become Available.',
        actionLabel: 'Deactivate',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() {
      _busyBusId = bus.id;
      _message = null;
    });
    try {
      await widget.authService.updateBusStatus(bus.id, targetStatus);
      if (!mounted) return;
      _showMessage(
        'Bus ${bus.busNumber} was marked $targetStatus.',
        MessageBannerType.success,
      );
      await _loadBuses(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to update bus status. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyBusId = null;
        });
      }
    }
  }

  Future<void> _deleteBus(Bus bus) async {
    if (_busyBusId != null) return;
    final bool confirmed = await _confirm(
      title: 'Delete bus?',
      message:
          '${bus.busNumber} will be permanently deleted. Buses with trips or a driver assignment cannot be deleted.',
      actionLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busyBusId = bus.id;
      _message = null;
    });
    try {
      await widget.authService.deleteBus(bus.id);
      if (!mounted) return;
      _showMessage(
        'Bus ${bus.busNumber} deleted successfully.',
        MessageBannerType.success,
      );
      await _loadBuses(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to delete bus. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyBusId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bus Management'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh buses',
            onPressed: _loading ? null : () => _loadBuses(),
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
            Text('Loading buses...'),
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
                CustomButton(text: 'Retry', onPressed: () => _loadBuses()),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadBuses(showSpinner: false),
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
                  title: 'Fleet Buses',
                  subtitle:
                      'Register buses, keep details current and manage active status.',
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: CustomButton(
                    key: const Key('add_bus_button'),
                    text: 'Add Bus',
                    width: 180,
                    onPressed: () => _openForm(),
                  ),
                ),
                if (_message != null) ...<Widget>[
                  const SizedBox(height: 12),
                  MessageBanner(type: _messageType, message: _message!),
                ],
                const SizedBox(height: 16),
                if (_buses.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No buses found. Add your first bus to start building the fleet.',
                      ),
                    ),
                  )
                else
                  ..._buses.map(
                    (Bus bus) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildBusCard(context, bus),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBusCard(BuildContext context, Bus bus) {
    final ThemeData theme = Theme.of(context);
    final AssignedDriver? driver = bus.assignedDriver;
    final bool busy = _busyBusId == bus.id;

    return Card(
      key: ValueKey<String>('bus_card_${bus.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    bus.busNumber,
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
                    color: bus.isActive
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    bus.status,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: bus.isActive
                          ? const Color(0xFF047857)
                          : const Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DetailRow(
              icon: Icons.directions_bus_outlined,
              label: 'Bus name',
              value: bus.busName ?? 'Not provided',
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.event_seat_outlined,
              label: 'Capacity',
              value: '${bus.capacity} seats',
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.category_outlined,
              label: 'Bus type',
              value: bus.typeLabel,
            ),
            const Divider(height: 20),
            DetailRow(
              icon: Icons.person_pin_circle_outlined,
              label: 'Assigned driver',
              value: driver == null
                  ? 'Not assigned'
                  : '${driver.displayName} (${driver.driverCode})',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                TextButton(
                  key: ValueKey<String>('edit_bus_${bus.id}'),
                  onPressed: busy ? null : () => _openForm(bus),
                  child: const Text('Edit'),
                ),
                TextButton(
                  key: ValueKey<String>('toggle_bus_${bus.id}'),
                  onPressed: busy ? null : () => _toggleStatus(bus),
                  child: Text(bus.isActive ? 'Deactivate' : 'Activate'),
                ),
                TextButton(
                  key: ValueKey<String>('delete_bus_${bus.id}'),
                  onPressed: busy ? null : () => _deleteBus(bus),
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
