import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/stop_form_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/route_ui.dart';

/// Admin screen for managing the ordered stops attached to a route.
class StopManagementScreen extends StatefulWidget {
  const StopManagementScreen({
    super.key,
    required this.authService,
    required this.route,
  });

  final AuthService authService;
  final BusRoute route;

  @override
  State<StopManagementScreen> createState() => _StopManagementScreenState();
}

class _StopManagementScreenState extends State<StopManagementScreen> {
  List<RouteStop> _stops = const <RouteStop>[];
  bool _loading = true;
  int? _busyStopId;
  String? _error;
  String? _message;
  MessageBannerType _messageType = MessageBannerType.success;

  @override
  void initState() {
    super.initState();
    _loadStops();
  }

  Future<void> _loadStops({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final List<RouteStop> stops = await widget.authService.fetchRouteStops(
        widget.route.id,
      );
      final List<RouteStop> ordered = List<RouteStop>.from(stops)
        ..sort((RouteStop a, RouteStop b) {
          final int byOrder = a.stopOrder.compareTo(b.stopOrder);
          return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
        });
      if (!mounted) return;
      setState(() {
        _stops = ordered;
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
          'Unable to load route stops right now. Please try again.';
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

  int get _nextOrder {
    int highest = 0;
    for (final RouteStop stop in _stops) {
      if (stop.stopOrder > highest) highest = stop.stopOrder;
    }
    return highest + 1;
  }

  Future<void> _openForm([RouteStop? stop]) async {
    setState(() {
      _message = null;
    });
    final RouteStop? saved = await Navigator.of(context).push<RouteStop>(
      MaterialPageRoute<RouteStop>(
        builder: (_) => StopFormScreen(
          authService: widget.authService,
          routeId: widget.route.id,
          stop: stop,
          nextOrder: _nextOrder,
          totalStops: _stops.length,
        ),
      ),
    );
    if (!mounted || saved == null) return;
    _showMessage(
      stop == null
          ? 'Stop "${saved.stopName}" added successfully.'
          : 'Stop "${saved.stopName}" updated successfully.',
      MessageBannerType.success,
    );
    await _loadStops(showSpinner: false);
  }

  Future<void> _removeStop(RouteStop stop) async {
    if (_busyStopId != null) return;
    final bool confirmed = await showTreksoConfirmDialog(
      context: context,
      title: 'Remove stop from route?',
      message:
          '"${stop.stopName}" will be removed from this route and the remaining stops will be re-sequenced. The master stop record is preserved. Stops referenced by existing bookings or boarding records on this route cannot be removed.',
      actionLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busyStopId = stop.id;
      _message = null;
    });
    try {
      await widget.authService.removeRouteStop(widget.route.id, stop.id);
      if (!mounted) return;
      _showMessage(
        'Stop "${stop.stopName}" removed from this route.',
        MessageBannerType.success,
      );
      await _loadStops(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to remove stop from the route. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyStopId = null;
        });
      }
    }
  }

  Future<void> _moveStop(RouteStop stop, int direction) async {
    if (_busyStopId != null) return;
    final int targetOrder = stop.stopOrder + direction;
    if (targetOrder < 1 || targetOrder > _stops.length) return;

    setState(() {
      _busyStopId = stop.id;
      _message = null;
    });
    try {
      await widget.authService.updateRouteStop(
        widget.route.id,
        stop.id,
        <String, dynamic>{'stop_order': targetOrder},
      );
      if (!mounted) return;
      _showMessage(
        'Stop order updated successfully.',
        MessageBannerType.success,
      );
      await _loadStops(showSpinner: false);
    } on ApiException catch (exception) {
      if (!mounted) return;
      if (exception.isUnauthorized) {
        await _sessionExpired();
        return;
      }
      _showMessage(exception.userMessage, MessageBannerType.error);
    } catch (_) {
      _showMessage(
        'Unable to reorder stops right now. Please try again.',
        MessageBannerType.error,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyStopId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TreksoPageScaffold(
      title: 'Manage Stops',
      actions: <Widget>[
        IconButton(
          tooltip: 'Refresh stops',
          onPressed: _loading ? null : () => _loadStops(),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const TreksoLoadingState(message: 'Loading stops...');
    }
    if (_error != null) {
      return TreksoErrorState(message: _error!, onRetry: () => _loadStops());
    }

    final ThemeData theme = Theme.of(context);
    final BusRoute route = widget.route;
    return RefreshIndicator(
      onRefresh: () => _loadStops(showSpinner: false),
      child: TreksoScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        maxWidth: 880,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TreksoCard(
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
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.trip_origin_outlined,
                        size: 16,
                        color: TreksoColors.inkSoft,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          route.startLocation,
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: TreksoColors.textMuted,
                        ),
                      ),
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: TreksoColors.orangeDark,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          route.endLocation,
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide = constraints.maxWidth >= 620;
                final Widget addButton = CustomButton(
                  key: const Key('add_stop_button'),
                  text: 'Add Stop',
                  leadingIcon: Icons.add_rounded,
                  width: 170,
                  onPressed: _busyStopId == null ? () => _openForm() : null,
                );
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      const Expanded(
                        child: RouteSectionHeading(
                          title: 'Route Stops',
                          subtitle:
                              'Stops are shown in travel order and re-sequence automatically when changed.',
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
                      title: 'Route Stops',
                      subtitle:
                          'Stops are shown in travel order and re-sequence automatically when changed.',
                    ),
                    addButton,
                    const SizedBox(height: 12),
                  ],
                );
              },
            ),
            if (_message != null) ...<Widget>[
              MessageBanner(type: _messageType, message: _message!),
              const SizedBox(height: 16),
            ],
            if (_stops.isEmpty)
              TreksoEmptyState(
                icon: Icons.signpost_outlined,
                message:
                    'No stops have been added to this route yet. Add the first stop to define the route sequence.',
                action: TextButton.icon(
                  key: const Key('add_first_stop_button'),
                  onPressed: _busyStopId == null ? () => _openForm() : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add First Stop'),
                ),
              )
            else ...<Widget>[
              ...List<Widget>.generate(_stops.length, (int index) {
                final RouteStop stop = _stops[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildStopCard(
                    context,
                    stop,
                    isFirst: index == 0,
                    isLast: index == _stops.length - 1,
                  ),
                );
              }),
              const SizedBox(height: 4),
              Text(
                'Removing a stop from the route keeps the master stop record. Stops referenced by bookings or boarding records on this route are protected from removal.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStopCard(
    BuildContext context,
    RouteStop stop, {
    required bool isFirst,
    required bool isLast,
  }) {
    final ThemeData theme = Theme.of(context);
    final bool busy = _busyStopId == stop.id;
    final bool anotherBusy = _busyStopId != null;

    return TreksoCard(
      key: ValueKey<String>('stop_card_${stop.id}'),
      padding: const EdgeInsets.all(16),
      color: busy ? TreksoColors.canvas : TreksoColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: TreksoColors.orangeSoft,
                  borderRadius: BorderRadius.circular(TreksoRadius.sm),
                ),
                child: Text(
                  '${stop.stopOrder}',
                  style: theme.textTheme.titleMedium?.copyWith(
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
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(stop.address, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: TreksoColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(TreksoRadius.pill),
                  border: Border.all(color: TreksoColors.border),
                ),
                child: Text(
                  'Stop ${stop.stopOrder}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: TreksoColors.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              TreksoStatusBadge(
                label: 'Pickup',
                tone: stop.isPickupPoint
                    ? TreksoStatusTone.success
                    : TreksoStatusTone.neutral,
                icon: stop.isPickupPoint
                    ? Icons.check_rounded
                    : Icons.close_rounded,
              ),
              TreksoStatusBadge(
                label: 'Drop',
                tone: stop.isDropPoint
                    ? TreksoStatusTone.info
                    : TreksoStatusTone.neutral,
                icon: stop.isDropPoint
                    ? Icons.check_rounded
                    : Icons.close_rounded,
              ),
              if (stop.arrivalTime != null)
                TreksoStatusBadge(
                  label: stop.arrivalTime!,
                  tone: TreksoStatusTone.neutral,
                  icon: Icons.schedule_outlined,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              IconButton(
                key: ValueKey<String>('move_stop_up_${stop.id}'),
                tooltip: 'Move stop up',
                onPressed: anotherBusy || isFirst
                    ? null
                    : () => _moveStop(stop, -1),
                icon: const Icon(Icons.arrow_upward_rounded, size: 19),
              ),
              IconButton(
                key: ValueKey<String>('move_stop_down_${stop.id}'),
                tooltip: 'Move stop down',
                onPressed: anotherBusy || isLast
                    ? null
                    : () => _moveStop(stop, 1),
                icon: const Icon(Icons.arrow_downward_rounded, size: 19),
              ),
              TextButton.icon(
                key: ValueKey<String>('edit_stop_${stop.id}'),
                onPressed: anotherBusy ? null : () => _openForm(stop),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                key: ValueKey<String>('remove_stop_${stop.id}'),
                style: TextButton.styleFrom(
                  foregroundColor: TreksoColors.danger,
                ),
                onPressed: anotherBusy ? null : () => _removeStop(stop),
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Remove'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
