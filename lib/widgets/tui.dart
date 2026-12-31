import 'package:flutter/material.dart';

/// Shared palette helpers for the square, TUI-inspired visual language.
class TuiColors {
  static ColorScheme scheme(BuildContext context) =>
      Theme.of(context).colorScheme;

  static Color page(BuildContext context) => scheme(context).surface;

  static Color panel(BuildContext context) => scheme(context).surfaceContainer;

  static Color raised(BuildContext context) =>
      scheme(context).surfaceContainerHighest;

  static Color muted(BuildContext context) {
    final cs = scheme(context);
    final amount = cs.brightness == Brightness.dark ? 0.38 : 0.30;
    return Color.lerp(cs.onSurface, cs.surfaceContainer, amount)!;
  }

  static Color faint(BuildContext context) {
    final cs = scheme(context);
    final amount = cs.brightness == Brightness.dark ? 0.55 : 0.42;
    return Color.lerp(cs.onSurface, cs.surfaceContainer, amount)!;
  }

  static Color softAccent(BuildContext context, [double amount = 0.1]) {
    final cs = scheme(context);
    return Color.lerp(cs.surfaceContainer, cs.primary, amount)!;
  }

  static Color inputFill(BuildContext context) {
    final cs = scheme(context);
    return Color.lerp(cs.surfaceContainer, cs.surface, 0.32)!;
  }
}

class TuiPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? borderColor;
  final double? width;

  const TuiPanel({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.borderColor,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final cs = TuiColors.scheme(context);
    return Container(
      width: width,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? TuiColors.panel(context),
        border: Border.all(color: borderColor ?? cs.outlineVariant),
      ),
      child: child,
    );
  }
}

class TuiLabel extends StatelessWidget {
  final String text;
  final Color? color;
  final double size;
  final FontWeight weight;
  final bool uppercase;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  const TuiLabel(
    this.text, {
    super.key,
    this.color,
    this.size = 10,
    this.weight = FontWeight.w600,
    this.uppercase = true,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      uppercase ? text.toUpperCase() : text,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      style: TextStyle(
        color: color ?? TuiColors.muted(context),
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 1.05,
        height: 1.25,
      ),
    );
  }
}

class TuiButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool active;
  final bool dense;
  final bool expand;

  const TuiButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.active = false,
    this.dense = false,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = TuiColors.scheme(context);
    final enabled = onTap != null;
    final background = active ? cs.primary : TuiColors.panel(context);
    final foreground = active
        ? cs.onPrimary
        : (enabled ? cs.onSurface : TuiColors.faint(context));
    final borderColor = active
        ? cs.primary
        : (enabled ? cs.outlineVariant : TuiColors.faint(context));

    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        hoverColor: TuiColors.softAccent(context, 0.18),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Container(
          height: dense ? 32 : 40,
          padding: EdgeInsets.symmetric(horizontal: dense ? 10 : 14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final labelWidget = Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontSize: dense ? 10 : 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.15,
                ),
              );

              return Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: dense ? 14 : 16, color: foreground),
                    if (label.isNotEmpty) const SizedBox(width: 8),
                  ],
                  if (label.isNotEmpty)
                    if (constraints.hasBoundedWidth)
                      Flexible(child: labelWidget)
                    else
                      labelWidget,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class TuiIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool active;
  final bool dense;
  final double size;

  const TuiIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.active = false,
    this.dense = false,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final cs = TuiColors.scheme(context);
    final enabled = onTap != null;
    final background = active ? cs.primary : TuiColors.panel(context);
    final foreground = active
        ? cs.onPrimary
        : (enabled ? cs.onSurface : TuiColors.faint(context));
    final borderColor = active
        ? cs.primary
        : (enabled ? cs.outlineVariant : TuiColors.faint(context));
    final dimension = dense ? (size < 32 ? size : 32.0) : size;

    final button = Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        hoverColor: TuiColors.softAccent(context, 0.18),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: SizedBox(
          width: dimension,
          height: dimension,
          child: Icon(icon, size: dense ? 16 : 19, color: foreground),
        ),
      ),
    );

    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: cs.inverseSurface,
        border: Border.all(color: cs.outline),
      ),
      textStyle: TextStyle(
        color: cs.onInverseSurface,
        fontSize: 11,
        letterSpacing: 0.4,
      ),
      child: Semantics(button: true, label: tooltip, child: button),
    );
  }
}

InputDecoration tuiInputDecoration(
  BuildContext context, {
  String? labelText,
  String? hintText,
  Widget? prefixIcon,
  Widget? suffixIcon,
  bool dense = false,
}) {
  final cs = TuiColors.scheme(context);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: cs.outlineVariant),
  );
  final focused = OutlineInputBorder(
    borderRadius: BorderRadius.zero,
    borderSide: BorderSide(color: cs.primary, width: 1.5),
  );

  return InputDecoration(
    labelText: labelText?.toUpperCase(),
    hintText: hintText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    prefixIconColor: TuiColors.muted(context),
    suffixIconColor: TuiColors.muted(context),
    isDense: dense,
    filled: true,
    fillColor: TuiColors.inputFill(context),
    labelStyle: TextStyle(
      color: TuiColors.muted(context),
      fontSize: 11,
      letterSpacing: 1.0,
    ),
    floatingLabelStyle: TextStyle(
      color: cs.primary,
      fontSize: 11,
      letterSpacing: 1.0,
    ),
    hintStyle: TextStyle(color: TuiColors.faint(context), fontSize: 12),
    contentPadding: EdgeInsets.symmetric(
      horizontal: 12,
      vertical: dense ? 10 : 14,
    ),
    enabledBorder: border,
    focusedBorder: focused,
    errorBorder: border.copyWith(borderSide: BorderSide(color: cs.error)),
    focusedErrorBorder: focused.copyWith(
      borderSide: BorderSide(color: cs.error, width: 1.5),
    ),
    counterText: '',
    counterStyle: TextStyle(color: TuiColors.faint(context), fontSize: 10),
  );
}

class TuiDialog extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final List<Widget> actions;
  final double maxWidth;

  const TuiDialog({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.actions = const [],
    this.maxWidth = 520,
  });

  @override
  Widget build(BuildContext context) {
    final cs = TuiColors.scheme(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: TuiColors.panel(context),
            border: Border.all(color: cs.outline),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                decoration: BoxDecoration(
                  color: TuiColors.softAccent(context, 0.08),
                  border: Border(bottom: BorderSide(color: cs.outlineVariant)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TuiLabel(
                      title,
                      size: 12,
                      color: cs.onSurface,
                      weight: FontWeight.w700,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      TuiLabel(
                        subtitle!,
                        size: 8.5,
                        color: TuiColors.faint(context),
                      ),
                    ],
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: child,
                ),
              ),
              if (actions.isNotEmpty) ...[
                Container(height: 1, color: cs.outlineVariant),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: actions,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
