import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/route_form_screen.dart';
import 'package:trekso_employee_app/screens/stop_management_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/route_ui.dart';

/// Admin screen showing a single route, its ordered stops and quick actions.
class RouteDetailsScreen extends StatefulWidget {
  const RouteDetailsScreen({
    super.key,
    required this.authService,
    required this.routeId,
  });

  final AuthService authService;
  final int routeId;

  @override
  State<RouteDetailsScreen> createState() => _RouteDetailsScreenState();
}

class _RouteDetailsScreenState extends State<RouteDetailsScreen> {
  BusRoute? _route;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _message;
  MessageBannerType _messageType = MessageBannerType.success;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  Future<void> _loadRoute({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final BusRoute route = await widget.authService.fetchRoute(
        widget.routeId,
      );
      if (!mounted) return;
      setState(() {
        _route = route;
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
          'Unable to load this route right now. Please try again.';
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

  Future<void> _openEdit() async {
    final BusRoute? route = _route;
    if (route == null) return;
    setState(() {
      _message = null;
    });
    final BusRoute? saved = await Navigator.of(context).push<BusRoute>(
      MaterialPageRoute<BusRoute>(
        builder: (_) =>
            RouteFormScreen(authService: widget.authService, route: route),
      ),
    );
    if (!mounted || saved == null) return;
    setState(() {
      _route = saved;
    });
    _showMessage(
      'Route ${saved.routeCode} updated successfully.',
      MessageBannerType.success,
    );
    await _loadRoute(showSpinner: false);
  }

  Future<void> _openStops() async {
    final BusRoute? route = _route;
    if (route == null) return;
    setState(() {
      _message = null;
    });
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            StopManagementScreen(authService: widget.authService, route: route),
      ),
    );
    if (!mounted) return;
    await _loadRoute(showSpinner: false);
  }

  Future<void> _toggleStatus() async {
    final BusRoute? route = _route;
    if (route == null || _busy) return;
    final bool deactivating = route.isActive;
    final String targetStatus = deactivating ? 'Inactive' : 'Active';

    if (deactivating) {
      final bool confirmed = await showTreksoConfirmDialog(
        context: context,
        title: 'Deactivate route?',
        message:
            '${route.routeName} will be marked Inactive and hidden from the employee route list. Existing trips, bookings and stops are preserved.',
        actionLabel: 'Deactivate',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final BusRoute updated = await widget.authService.updateRouteStatus(
        route.id,
        targetStatus,
      );
      if (!mounted) return;
      setState(() {
        _route = updated;
      });
      _showMessage(
        targetStatus == 'Active'
            ? 'Route ${updated.routeCode} activated successfully.'
            : 'Route ${updated.routeCode} deactivated successfully.',
        MessageBannerType.success,
      );
      await _loadRoute(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to update route status. Please try again.',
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
    return TreksoPageScaffold(
      title: 'Route Details',
      actions: <Widget>[
        IconButton(
          tooltip: 'Refresh route',
          onPressed: _loading ? null : () => _loadRoute(),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const TreksoLoadingState(message: 'Loading route...');
    }
    if (_error != null) {
      return TreksoErrorState(message: _error!, onRetry: () => _loadRoute());
    }
    final BusRoute? route = _route;
    if (route == null) {
      return TreksoErrorState(
        message: 'Route details are unavailable.',
        onRetry: () => _loadRoute(),
      );
    }

    final ThemeData theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () => _loadRoute(showSpinner: false),
      child: TreksoScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const RouteSectionHeading(
              title: 'Route Overview',
              subtitle:
                  'Route information, status and configured stop sequence',
            ),
            if (_message != null) ...<Widget>[
              MessageBanner(type: _messageType, message: _message!),
              const SizedBox(height: 16),
            ],
            TreksoCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: TreksoColors.ink,
                          borderRadius: BorderRadius.circular(TreksoRadius.md),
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
                              route.routeName,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 3),
                            TreksoEyebrow(route.routeCode),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TreksoStatusBadge(
                        label: route.statusLabel,
                        tone: TreksoStatusBadge.busTone(route.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  DetailRow(
                    icon: Icons.trip_origin_outlined,
                    label: 'Starting point',
                    value: route.startLocation,
                  ),
                  const Divider(height: 20),
                  DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Destination',
                    value: route.endLocation,
                  ),
                  const Divider(height: 20),
                  DetailRow(
                    icon: Icons.timer_outlined,
                    label: 'Estimated duration',
                    value: route.durationLabel,
                  ),
                  const Divider(height: 20),
                  DetailRow(
                    icon: Icons.notes_outlined,
                    label: 'Description',
                    value: route.description ?? 'Not provided',
                  ),
                  const Divider(height: 20),
                  DetailRow(
                    icon: Icons.signpost_outlined,
                    label: 'Stops',
                    value: '${route.stops.length} configured',
                  ),
                  const Divider(height: 20),
                  DetailRow(
                    icon: Icons.event_note_outlined,
                    label: 'Trips',
                    value: '${route.tripsCount} associated',
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      TextButton.icon(
                        key: const Key('route_details_edit_button'),
                        onPressed: _busy ? null : _openEdit,
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Edit Route'),
                      ),
                      TextButton.icon(
                        key: const Key('route_details_manage_stops_button'),
                        onPressed: _busy ? null : _openStops,
                        icon: const Icon(Icons.signpost_outlined, size: 17),
                        label: const Text('Manage Stops'),
                      ),
                      TextButton.icon(
                        key: const Key('route_details_toggle_status_button'),
                        onPressed: _busy ? null : _toggleStatus,
                        icon: Icon(
                          route.isActive
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_circle_outline_rounded,
                          size: 17,
                        ),
                        label: Text(route.isActive ? 'Deactivate' : 'Activate'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            RouteSectionHeading(
              title: 'Ordered Stops',
              subtitle:
                  'Stops appear in the sequence used for trips and employee listings',
              trailing: TextButton.icon(
                onPressed: _busy ? null : _openStops,
                icon: const Icon(Icons.tune_rounded, size: 17),
                label: const Text('Manage'),
              ),
            ),
            if (route.stops.isEmpty)
              const TreksoEmptyState(
                icon: Icons.signpost_outlined,
                message:
                    'No stops have been added to this route yet. Open Manage Stops to add the first stop.',
                compact: true,
              )
            else
              ...route.stops.map(
                (RouteStop stop) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TreksoCard(
                    key: ValueKey<String>('route_details_stop_${stop.id}'),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: TreksoColors.orangeSoft,
                            borderRadius: BorderRadius.circular(
                              TreksoRadius.sm,
                            ),
                          ),
                          child: Text(
                            '${stop.stopOrder}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: TreksoColors.orangeDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                stop.stopName,
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                stop.address,
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: <Widget>[
                                  TreksoStatusBadge(
                                    label: stop.availabilityLabel,
                                    tone: stop.isPickupPoint || stop.isDropPoint
                                        ? TreksoStatusTone.info
                                        : TreksoStatusTone.neutral,
                                  ),
                                  if (stop.arrivalTime != null)
                                    TreksoStatusBadge(
                                      label: stop.arrivalTime!,
                                      tone: TreksoStatusTone.neutral,
                                      icon: Icons.schedule_outlined,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
