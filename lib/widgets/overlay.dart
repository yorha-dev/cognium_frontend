import 'package:flutter/material.dart';

import 'package:cognium_frontend/error/error_handler.dart';
import 'package:cognium_frontend/widgets/tui.dart';

class AlertOverlay extends StatelessWidget {
  final AppError notification;
  final VoidCallback onDismiss;

  const AlertOverlay({
    super.key,
    required this.notification,
    required this.onDismiss,
  });

  Color _accentColor(ColorScheme cs) {
    switch (notification.severity) {
      case ErrorSeverity.info:
        return cs.tertiary;
      case ErrorSeverity.warning:
        return cs.tertiary;
      case ErrorSeverity.error:
        return cs.error;
      case ErrorSeverity.critical:
        return cs.error;
    }
  }

  IconData get _icon {
    switch (notification.severity) {
      case ErrorSeverity.info:
        return Icons.info_outline;
      case ErrorSeverity.warning:
        return Icons.warning_amber_rounded;
      case ErrorSeverity.error:
        return Icons.error_outline;
      case ErrorSeverity.critical:
        return Icons.gpp_bad_outlined;
    }
  }

  String get _title {
    switch (notification.category) {
      case ErrorCategory.database:
        return 'DATABASE';
      case ErrorCategory.file:
        return 'FILE';
      case ErrorCategory.inference:
        return 'INFERENCE';
      case ErrorCategory.internal:
        return 'INTERNAL';
      case ErrorCategory.network:
        return 'NETWORK';
      case ErrorCategory.unknow:
        return 'UNKNOWN';
    }
  }

  String get _severityLabel {
    switch (notification.severity) {
      case ErrorSeverity.info:
        return 'INFO';
      case ErrorSeverity.warning:
        return 'WARNING';
      case ErrorSeverity.error:
        return 'ERROR';
      case ErrorSeverity.critical:
        return 'CRITICAL';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = TuiColors.scheme(context);
    final accent = _accentColor(cs);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(16 * (1 - value), 0),
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: TuiColors.panel(context),
          border: Border(
            left: BorderSide(color: accent, width: 4),
            top: BorderSide(color: cs.outline),
            right: BorderSide(color: cs.outline),
            bottom: BorderSide(color: cs.outline),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: accent,
                    border: Border.all(color: cs.outline),
                  ),
                  child: Icon(_icon, size: 15, color: cs.surface),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: TuiLabel(
                      '$_title // $_severityLabel',
                      size: 9.5,
                      color: cs.onSurface,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                TuiIconButton(
                  icon: Icons.close,
                  tooltip: 'Dismiss notification',
                  dense: true,
                  size: 28,
                  onTap: onDismiss,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 36, right: 4),
              child: Text(
                notification.userMessage,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: TuiColors.muted(context),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
