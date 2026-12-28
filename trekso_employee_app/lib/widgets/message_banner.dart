import 'package:flutter/material.dart';

/// Visual tone for [MessageBanner].
enum MessageBannerType { error, info, success, warning }

/// Reusable inline status message used across authentication screens.
class MessageBanner extends StatelessWidget {
  const MessageBanner({
    super.key,
    required this.message,
    this.type = MessageBannerType.info,
  });

  final String message;
  final MessageBannerType type;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _BannerStyle style = _styleFor(type, theme);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(style.icon, color: style.foreground, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: style.foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static _BannerStyle _styleFor(MessageBannerType type, ThemeData theme) {
    switch (type) {
      case MessageBannerType.error:
        return const _BannerStyle(
          icon: Icons.error_outline,
          foreground: Color(0xFFB91C1C),
          background: Color(0xFFFEF2F2),
          border: Color(0xFFFECACA),
        );
      case MessageBannerType.success:
        return const _BannerStyle(
          icon: Icons.check_circle_outline,
          foreground: Color(0xFF047857),
          background: Color(0xFFECFDF5),
          border: Color(0xFFA7F3D0),
        );
      case MessageBannerType.warning:
        return const _BannerStyle(
          icon: Icons.warning_amber_rounded,
          foreground: Color(0xFFB45309),
          background: Color(0xFFFFFBEB),
          border: Color(0xFFFDE68A),
        );
      case MessageBannerType.info:
        return _BannerStyle(
          icon: Icons.info_outline,
          foreground: theme.colorScheme.primary,
          background: Color(0xFFEFF6FF),
          border: Color(0xFFBFDBFE),
        );
    }
  }
}

class _BannerStyle {
  const _BannerStyle({
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
  });

  final IconData icon;
  final Color foreground;
  final Color background;
  final Color border;
}
