import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Interactive seat selection widget built with a [StatefulWidget].
///
/// Tapping a seat selects or deselects it. The selected seats are stored in
/// [_selectedSeats] and the UI rebuilds through `setState()` so the seat
/// styling and selected count stay in sync.
class SeatSelectionWidget extends StatefulWidget {
  const SeatSelectionWidget({
    super.key,
    this.totalSeats = 12,
    this.maxColumns = 4,
  });

  final int totalSeats;
  final int maxColumns;

  @override
  State<SeatSelectionWidget> createState() => _SeatSelectionWidgetState();
}

class _SeatSelectionWidgetState extends State<SeatSelectionWidget> {
  final Set<int> _selectedSeats = <int>{};

  void _toggleSeat(int seatNumber) {
    setState(() {
      if (_selectedSeats.contains(seatNumber)) {
        _selectedSeats.remove(seatNumber);
      } else {
        _selectedSeats.add(seatNumber);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<int> seatNumbers = List<int>.generate(
      widget.totalSeats,
      (int index) => index + 1,
    );
    final List<int> sortedSelectedSeats = _selectedSeats.toList()..sort();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Select Your Seat', style: theme.textTheme.titleMedium),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Selected Seats: ${_selectedSeats.length}',
                    key: const Key('selected_seat_count'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              sortedSelectedSeats.isEmpty
                  ? 'Tap a seat to select or deselect it.'
                  : 'Your seats: ${sortedSelectedSeats.join(', ')}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final int adaptiveColumns = math.max(
                  2,
                  math.min(
                    widget.maxColumns,
                    (constraints.maxWidth / 72).floor(),
                  ),
                );

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: seatNumbers.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: adaptiveColumns,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.1,
                  ),
                  itemBuilder: (BuildContext context, int index) {
                    final int seatNumber = seatNumbers[index];
                    final bool isSelected = _selectedSeats.contains(seatNumber);

                    return Semantics(
                      button: true,
                      selected: isSelected,
                      label: 'Seat $seatNumber',
                      child: Material(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outlineVariant,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: Key('seat_$seatNumber'),
                          onTap: () => _toggleSeat(seatNumber),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.event_seat
                                      : Icons.event_seat_outlined,
                                  size: 22,
                                  color: isSelected
                                      ? Colors.white
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$seatNumber',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: isSelected
                                        ? Colors.white
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                _SeatLegendItem(
                  color: theme.colorScheme.surface,
                  borderColor: theme.colorScheme.outlineVariant,
                  label: 'Available',
                ),
                _SeatLegendItem(
                  color: theme.colorScheme.primary,
                  borderColor: theme.colorScheme.primary,
                  label: 'Selected',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SeatLegendItem extends StatelessWidget {
  const _SeatLegendItem({
    required this.color,
    required this.borderColor,
    required this.label,
  });

  final Color color;
  final Color borderColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
