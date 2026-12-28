import 'package:flutter/material.dart';

import 'package:trekso_employee_app/widgets/info_card.dart';

/// Responsive grid for dashboard [InfoCard] widgets.
class InfoCardGrid extends StatelessWidget {
  const InfoCardGrid({super.key, required this.cards});

  final List<InfoCard> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns;
        if (width >= 880) {
          columns = 4;
        } else if (width >= 340) {
          columns = 2;
        } else {
          columns = 1;
        }
        const double spacing = 12;
        final double itemWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((InfoCard card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }
}
