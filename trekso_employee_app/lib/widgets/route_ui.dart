import 'package:flutter/material.dart';

/// Shared tokens and presentation widgets used by the Day 13 route and stop
/// management screens.
///
/// These are kept local to the feature so the route module stays
/// self-contained and does not depend on unrelated in-progress design-system
/// work elsewhere in the application.
abstract final class TreksoColors {
  static const Color orange = Color(0xFFF04418);
  static const Color orangeDark = Color(0xFFC9340E);
  static const Color orangeSoft = Color(0xFFFFF1EC);
  static const Color orangeBorder = Color(0xFFFFD8CB);

  static const Color ink = Color(0xFF171717);
  static const Color inkSoft = Color(0xFF2B2B2B);
  static const Color white = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFF7F7F7);
  static const Color surfaceMuted = Color(0xFFF1F1F1);
  static const Color textMuted = Color(0xFF777777);
  static const Color textSubtle = Color(0xFF9A9A9A);
  static const Color border = Color(0xFFEAEAEA);
  static const Color borderStrong = Color(0xFFD9D9D9);

  static const Color success = Color(0xFF087A55);
  static const Color successSoft = Color(0xFFEAF8F1);
  static const Color successBorder = Color(0xFFBFE9D4);

  static const Color warning = Color(0xFF9A5A05);
  static const Color warningSoft = Color(0xFFFFF5E5);
  static const Color warningBorder = Color(0xFFF4D7A5);

  static const Color danger = Color(0xFFB42318);
  static const Color dangerSoft = Color(0xFFFEF1F0);
  static const Color dangerBorder = Color(0xFFF6C8C4);

  static const Color info = Color(0xFF175CD3);
  static const Color infoSoft = Color(0xFFEEF4FF);
  static const Color infoBorder = Color(0xFFC7D9FF);
}

abstract final class TreksoSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
}

abstract final class TreksoRadius {
  static const double xs = 8;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double xxl = 26;
  static const double pill = 999;

  static const BorderRadius xsAll = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

abstract final class TreksoShadows {
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(color: Color(0x0A171717), blurRadius: 18, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x05171717), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> raised = <BoxShadow>[
    BoxShadow(color: Color(0x1A171717), blurRadius: 28, offset: Offset(0, 12)),
  ];
}

/// Semantic tone for [TreksoStatusBadge].
enum TreksoStatusTone { neutral, success, warning, danger, info, brand }

/// Compact status pill used for routes and stops.
class TreksoStatusBadge extends StatelessWidget {
  const TreksoStatusBadge({
    super.key,
    required this.label,
    this.tone = TreksoStatusTone.neutral,
    this.icon,
  });

  final String label;
  final TreksoStatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final _BadgePalette palette = _paletteFor(tone);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(TreksoRadius.pill),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: palette.foreground),
            const SizedBox(width: 5),
          ] else ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: palette.foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.1,
              color: palette.foreground,
            ),
          ),
        ],
      ),
    );
  }

  /// Maps a route or bus status returned by the API to a semantic badge tone.
  static TreksoStatusTone busTone(String status) {
    switch (status.trim().toLowerCase()) {
      case 'active':
        return TreksoStatusTone.success;
      case 'maintenance':
        return TreksoStatusTone.warning;
      case 'inactive':
        return TreksoStatusTone.danger;
      default:
        return TreksoStatusTone.neutral;
    }
  }

  static _BadgePalette _paletteFor(TreksoStatusTone tone) {
    switch (tone) {
      case TreksoStatusTone.success:
        return const _BadgePalette(
          foreground: TreksoColors.success,
          background: TreksoColors.successSoft,
          border: TreksoColors.successBorder,
        );
      case TreksoStatusTone.warning:
        return const _BadgePalette(
          foreground: TreksoColors.warning,
          background: TreksoColors.warningSoft,
          border: TreksoColors.warningBorder,
        );
      case TreksoStatusTone.danger:
        return const _BadgePalette(
          foreground: TreksoColors.danger,
          background: TreksoColors.dangerSoft,
          border: TreksoColors.dangerBorder,
        );
      case TreksoStatusTone.info:
        return const _BadgePalette(
          foreground: TreksoColors.info,
          background: TreksoColors.infoSoft,
          border: TreksoColors.infoBorder,
        );
      case TreksoStatusTone.brand:
        return const _BadgePalette(
          foreground: TreksoColors.orangeDark,
          background: TreksoColors.orangeSoft,
          border: TreksoColors.orangeBorder,
        );
      case TreksoStatusTone.neutral:
        return const _BadgePalette(
          foreground: TreksoColors.inkSoft,
          background: TreksoColors.surfaceMuted,
          border: TreksoColors.border,
        );
    }
  }
}

class _BadgePalette {
  const _BadgePalette({
    required this.foreground,
    required this.background,
    required this.border,
  });

  final Color foreground;
  final Color background;
  final Color border;
}

/// Standard surface with consistent radius, border and subtle shadow.
class TreksoCard extends StatelessWidget {
  const TreksoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(TreksoSpacing.lg),
    this.onTap,
    this.color = TreksoColors.white,
    this.borderColor = TreksoColors.border,
    this.borderRadius = TreksoRadius.lg,
    this.showShadow = true,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final double borderRadius;
  final bool showShadow;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final Widget content = Padding(padding: padding, child: child);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor),
        boxShadow: showShadow ? TreksoShadows.card : const <BoxShadow>[],
      ),
      child: Material(
        color: Colors.transparent,
        child: onTap == null
            ? content
            : Semantics(
                button: true,
                label: semanticLabel,
                child: InkWell(
                  borderRadius: BorderRadius.circular(borderRadius),
                  onTap: onTap,
                  child: content,
                ),
              ),
      ),
    );
  }
}

/// Page frame with a title and optional actions.
class TreksoPageScaffold extends StatelessWidget {
  const TreksoPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const <Widget>[],
  });

  final String title;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            const Icon(Icons.directions_bus_filled_rounded, size: 24),
            const SizedBox(width: 10),
            Flexible(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: <Widget>[
          ...actions,
          const SizedBox(width: TreksoSpacing.xs),
        ],
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}

/// Centres page content and applies a responsive gutter.
class TreksoScrollView extends StatelessWidget {
  const TreksoScrollView({
    super.key,
    required this.child,
    this.maxWidth = 960,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 36),
    this.physics,
    this.controller,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final ScrollPhysics? physics;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: controller,
      physics: physics,
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}

/// Small overline label used to introduce grouped content.
class TreksoEyebrow extends StatelessWidget {
  const TreksoEyebrow(this.text, {super.key, this.color = TreksoColors.orange});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.25,
        color: color,
        height: 1.2,
      ),
    );
  }
}

/// Shows a confirmation dialog and returns true only on confirmation.
Future<bool> showTreksoConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String actionLabel,
  bool destructive = true,
  IconData? icon,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      final Color accent = destructive
          ? TreksoColors.danger
          : TreksoColors.orange;
      final Color accentSoft = destructive
          ? TreksoColors.dangerSoft
          : TreksoColors.orangeSoft;

      return AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accentSoft,
                borderRadius: BorderRadius.circular(TreksoRadius.sm),
              ),
              child: Icon(
                icon ??
                    (destructive
                        ? Icons.warning_amber_rounded
                        : Icons.help_outline_rounded),
                color: accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(title),
              ),
            ),
          ],
        ),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: TreksoColors.danger)
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(actionLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Section title with an optional supporting subtitle and trailing action.
class RouteSectionHeading extends StatelessWidget {
  const RouteSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: TreksoSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      width: 4,
                      height: 18,
                      decoration: BoxDecoration(
                        color: TreksoColors.orange,
                        borderRadius: BorderRadius.circular(TreksoRadius.pill),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(title, style: theme.textTheme.titleLarge),
                    ),
                  ],
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: Text(subtitle!, style: theme.textTheme.bodySmall),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: TreksoSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Full-page loading state with a concise message.
class TreksoLoadingState extends StatelessWidget {
  const TreksoLoadingState({
    super.key,
    required this.message,
    this.showSkeleton = true,
    this.maxWidth = 960,
  });

  final String message;
  final bool showSkeleton;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              if (showSkeleton) ...<Widget>[
                const SizedBox(height: 24),
                const _SkeletonBlock(height: 96, radius: TreksoRadius.lg),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final bool compact = constraints.maxWidth < 620;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: <Widget>[
                        SizedBox(
                          width: compact
                              ? constraints.maxWidth
                              : (constraints.maxWidth - 14) / 2,
                          child: const _SkeletonBlock(height: 150),
                        ),
                        SizedBox(
                          width: compact
                              ? constraints.maxWidth
                              : (constraints.maxWidth - 14) / 2,
                          child: const _SkeletonBlock(height: 150),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height, this.radius = TreksoRadius.lg});

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: TreksoColors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: TreksoColors.border),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _bar(width: 112, height: 12),
          const SizedBox(height: 12),
          _bar(width: double.infinity, height: 10),
          const SizedBox(height: 8),
          _bar(width: 190, height: 10),
        ],
      ),
    );
  }

  Widget _bar({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: TreksoColors.surfaceMuted,
        borderRadius: BorderRadius.circular(TreksoRadius.pill),
      ),
    );
  }
}

/// Network or server failure state with a clear retry action.
class TreksoErrorState extends StatelessWidget {
  const TreksoErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.maxWidth = 720,
  });

  final String message;
  final VoidCallback onRetry;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: TreksoCard(
            padding: const EdgeInsets.all(TreksoSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: TreksoColors.dangerSoft,
                    borderRadius: BorderRadius.circular(TreksoRadius.md),
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    color: TreksoColors.danger,
                    size: 24,
                  ),
                ),
                const SizedBox(height: TreksoSpacing.md),
                Text(
                  'Unable to load this page',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: TreksoSpacing.xs),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: TreksoColors.danger,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: TreksoSpacing.lg),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Friendly empty state for lists and data panels.
class TreksoEmptyState extends StatelessWidget {
  const TreksoEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TreksoCard(
      padding: EdgeInsets.all(compact ? TreksoSpacing.lg : TreksoSpacing.xl),
      child: Column(
        children: <Widget>[
          Container(
            width: compact ? 44 : 56,
            height: compact ? 44 : 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TreksoColors.orangeSoft,
              borderRadius: BorderRadius.circular(TreksoRadius.lg),
            ),
            child: Icon(
              icon,
              color: TreksoColors.orangeDark,
              size: compact ? 22 : 28,
            ),
          ),
          const SizedBox(height: TreksoSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: TreksoColors.textMuted),
          ),
          if (action != null) ...<Widget>[
            const SizedBox(height: TreksoSpacing.lg),
            action!,
          ],
        ],
      ),
    );
  }
}
