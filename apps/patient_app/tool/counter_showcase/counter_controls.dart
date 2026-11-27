import 'package:flutter/material.dart';

/// Shared counter control. Its shape, spacing and states follow the terminal mockup.
class CounterButton extends StatelessWidget {
  const CounterButton({
    required this.label,
    required this.onPressed,
    this.selected,
    this.primary = false,
    this.compact = false,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool? selected;
  final bool primary;
  final bool compact;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    final active = selected == true;
    final foreground = !enabled
        ? scheme.onSurfaceVariant
        : active
        ? scheme.surface
        : primary
        ? scheme.onPrimary
        : scheme.onSurface;
    final background = !enabled
        ? scheme.surfaceContainerHighest
        : active
        ? scheme.onSurface
        : primary
        ? scheme.primary
        : scheme.surface;
    final radius = BorderRadius.circular(compact ? 999 : 14);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: primary || active ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 44 : 56),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 13 : 18, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: foreground, size: compact ? 14 : 22),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: foreground,
                        fontSize: compact ? 13 : 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
