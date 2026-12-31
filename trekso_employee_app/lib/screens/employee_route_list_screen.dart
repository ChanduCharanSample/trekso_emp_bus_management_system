import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/route_ui.dart';

/// Employee screen listing active routes and their ordered stops.
class EmployeeRouteListScreen extends StatefulWidget {
  const EmployeeRouteListScreen({super.key, required this.authService});

  final AuthService authService;

  @override
  State<EmployeeRouteListScreen> createState() =>
      _EmployeeRouteListScreenState();
}

class _EmployeeRouteListScreenState extends State<EmployeeRouteListScreen> {
  List<BusRoute> _routes = const <BusRoute>[];
  bool _loading = true;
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
      final List<BusRoute> routes = await widget.authService
          .fetchEmployeeRoutes();
      final List<BusRoute> activeRoutes = routes
          .where((BusRoute route) => route.isActive)
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _routes = activeRoutes;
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
          'Unable to load available routes right now. Please try again.';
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

  @override
  Widget build(BuildContext context) {
    return TreksoPageScaffold(
      title: 'Available Routes',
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
        maxWidth: 880,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const RouteSectionHeading(
              title: 'Active Routes',
              subtitle:
                  'Browse active routes and their stops in travel order, including pickup and drop availability.',
            ),
            if (_message != null) ...<Widget>[
              MessageBanner(type: _messageType, message: _message!),
              const SizedBox(height: 16),
            ],
            if (_routes.isEmpty)
              const TreksoEmptyState(
                icon: Icons.route_outlined,
                message:
                    'No active routes are available right now. Please check back later.',
              )
            else
              ..._routes.map(
                (BusRoute route) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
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

    return TreksoCard(
      key: ValueKey<String>('employee_route_card_${route.id}'),
      padding: const EdgeInsets.all(18),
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
                    Text(route.routeName, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 3),
                    TreksoEyebrow(route.routeCode),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TreksoStatusBadge(
                label: route.statusLabel,
                tone: TreksoStatusTone.success,
                icon: Icons.check_circle_outline_rounded,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: TreksoColors.canvas,
              borderRadius: BorderRadius.circular(TreksoRadius.md),
              border: Border.all(color: TreksoColors.border),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.trip_origin_outlined,
                  size: 17,
                  color: TreksoColors.inkSoft,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    route.startLocation,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 17,
                    color: TreksoColors.textMuted,
                  ),
                ),
                const Icon(
                  Icons.location_on_outlined,
                  size: 17,
                  color: TreksoColors.orangeDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    route.endLocation,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (route.description != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(route.description!, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              const Icon(
                Icons.signpost_outlined,
                size: 17,
                color: TreksoColors.inkSoft,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Stops (${route.stops.length})',
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (route.stops.isEmpty)
            Text(
              'No stops are listed for this route yet.',
              style: theme.textTheme.bodySmall,
            )
          else
            ...List<Widget>.generate(route.stops.length, (int index) {
              final RouteStop stop = route.stops[index];
              final bool isLast = index == route.stops.length - 1;
              return _buildStopRow(context, route, stop, isLast: isLast);
            }),
        ],
      ),
    );
  }

  Widget _buildStopRow(
    BuildContext context,
    BusRoute route,
    RouteStop stop, {
    required bool isLast,
  }) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      key: ValueKey<String>('employee_stop_${route.id}_${stop.id}'),
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TreksoColors.orangeSoft,
              borderRadius: BorderRadius.circular(TreksoRadius.pill),
            ),
            child: Text(
              '${stop.stopOrder}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: TreksoColors.orangeDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(stop.stopName, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(stop.address, style: theme.textTheme.bodySmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (stop.isPickupPoint)
                      const TreksoStatusBadge(
                        label: 'Pickup',
                        tone: TreksoStatusTone.success,
                        icon: Icons.check_rounded,
                      ),
                    if (stop.isDropPoint)
                      const TreksoStatusBadge(
                        label: 'Drop',
                        tone: TreksoStatusTone.info,
                        icon: Icons.check_rounded,
                      ),
                    if (!stop.isPickupPoint && !stop.isDropPoint)
                      const TreksoStatusBadge(
                        label: 'Not available for pickup or drop',
                        tone: TreksoStatusTone.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
