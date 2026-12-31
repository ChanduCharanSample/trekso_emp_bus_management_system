import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/route_details_screen.dart';
import 'package:trekso_employee_app/screens/route_form_screen.dart';
import 'package:trekso_employee_app/screens/stop_management_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/route_ui.dart';

/// Admin screen for listing, adding, editing, activating and managing routes.
class AdminRouteListScreen extends StatefulWidget {
  const AdminRouteListScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AdminRouteListScreen> createState() => _AdminRouteListScreenState();
}

class _AdminRouteListScreenState extends State<AdminRouteListScreen> {
  List<BusRoute> _routes = const <BusRoute>[];
  bool _loading = true;
  int? _busyRouteId;
  String? _error;
  String? _message;
  MessageBannerType _messageType = MessageBannerType.success;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  Future<void> _loadRoutes({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final List<BusRoute> routes = await widget.authService.fetchRoutes();
      if (!mounted) return;
      setState(() {
        _routes = routes;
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
          'Unable to load routes right now. Please try again.';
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

  Future<void> _openForm([BusRoute? route]) async {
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
    _showMessage(
      route == null
          ? 'Route ${saved.routeCode} created successfully.'
          : 'Route ${saved.routeCode} updated successfully.',
      MessageBannerType.success,
    );
    await _loadRoutes(showSpinner: false);
  }

  Future<void> _openDetails(BusRoute route) async {
    setState(() {
      _message = null;
    });
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RouteDetailsScreen(
          authService: widget.authService,
          routeId: route.id,
        ),
      ),
    );
    if (!mounted) return;
    await _loadRoutes(showSpinner: false);
  }

  Future<void> _openStops(BusRoute route) async {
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
    await _loadRoutes(showSpinner: false);
  }

  Future<void> _toggleStatus(BusRoute route) async {
    if (_busyRouteId != null) return;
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
      _busyRouteId = route.id;
      _message = null;
    });
    try {
      final BusRoute updated = await widget.authService.updateRouteStatus(
        route.id,
        targetStatus,
      );
      if (!mounted) return;
      _showMessage(
        targetStatus == 'Active'
            ? 'Route ${updated.routeCode} activated successfully.'
            : 'Route ${updated.routeCode} deactivated successfully.',
        MessageBannerType.success,
      );
      await _loadRoutes(showSpinner: false);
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
          _busyRouteId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TreksoPageScaffold(
      title: 'Route Management',
      actions: <Widget>[
        IconButton(
          tooltip: 'Refresh routes',
          onPressed: _loading ? null : () => _loadRoutes(),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const TreksoLoadingState(message: 'Loading routes...');
    }

    if (_error != null) {
      return TreksoErrorState(message: _error!, onRetry: () => _loadRoutes());
    }

    return RefreshIndicator(
      onRefresh: () => _loadRoutes(showSpinner: false),
      child: TreksoScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide = constraints.maxWidth >= 640;
                final Widget addButton = CustomButton(
                  key: const Key('add_route_button'),
                  text: 'Add Route',
                  leadingIcon: Icons.add_rounded,
                  width: 170,
                  onPressed: () => _openForm(),
                );
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      const Expanded(
                        child: RouteSectionHeading(
                          title: 'Routes',
                          subtitle:
                              'Create routes, manage ordered stops and control which routes employees can see.',
                        ),
                      ),
                      const SizedBox(width: TreksoSpacing.md),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: addButton,
                      ),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const RouteSectionHeading(
                      title: 'Routes',
                      subtitle:
                          'Create routes, manage ordered stops and control which routes employees can see.',
                    ),
                    addButton,
                    const SizedBox(height: 12),
                  ],
                );
              },
            ),
            if (_message != null) ...<Widget>[
              const SizedBox(height: 4),
              MessageBanner(type: _messageType, message: _message!),
            ],
            const SizedBox(height: 16),
            if (_routes.isEmpty)
              TreksoEmptyState(
                icon: Icons.route_outlined,
                message:
                    'No routes found. Add your first route to start building the route network.',
                action: TextButton.icon(
                  key: const Key('add_first_route_button'),
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add First Route'),
                ),
              )
            else
              ..._routes.map(
                (BusRoute route) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildRouteCard(context, route),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteCard(BuildContext context, BusRoute route) {
    final ThemeData theme = Theme.of(context);
    final bool busy = _busyRouteId == route.id;

    return TreksoCard(
      key: ValueKey<String>('route_card_${route.id}'),
      padding: const EdgeInsets.all(18),
      color: busy ? TreksoColors.canvas : TreksoColors.white,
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
          if (route.description != null) ...<Widget>[
            const Divider(height: 20),
            DetailRow(
              icon: Icons.notes_outlined,
              label: 'Description',
              value: route.description!,
            ),
          ],
          if (route.stops.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: route.stops
                  .map(
                    (RouteStop stop) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: TreksoColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(TreksoRadius.pill),
                        border: Border.all(color: TreksoColors.border),
                      ),
                      child: Text(
                        '${stop.stopOrder}. ${stop.stopName}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: TreksoColors.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              TextButton.icon(
                key: ValueKey<String>('view_route_${route.id}'),
                onPressed: busy ? null : () => _openDetails(route),
                icon: const Icon(Icons.visibility_outlined, size: 17),
                label: const Text('Details'),
              ),
              TextButton.icon(
                key: ValueKey<String>('manage_stops_${route.id}'),
                onPressed: busy ? null : () => _openStops(route),
                icon: const Icon(Icons.signpost_outlined, size: 17),
                label: const Text('Manage Stops'),
              ),
              TextButton.icon(
                key: ValueKey<String>('edit_route_${route.id}'),
                onPressed: busy ? null : () => _openForm(route),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                key: ValueKey<String>('toggle_route_${route.id}'),
                onPressed: busy ? null : () => _toggleStatus(route),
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
    );
  }
}
