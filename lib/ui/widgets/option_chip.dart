import 'package:flutter/material.dart';

import 'pro_badge.dart';

/// Selectable option. A locked chip is never disabled — tapping it is how the
/// user discovers the paywall, so it stays fully interactive and only *looks*
/// restrained.
class OptionChip extends StatelessWidget {
  const OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.locked = false,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final bool locked;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = selected
        ? scheme.primary.withValues(alpha: 0.14)
        : scheme.surfaceContainerHigh;
    final border = selected ? scheme.primary : Colors.transparent;
    final foreground = selected
        ? scheme.primary
        : locked
        ? scheme.onSurfaceVariant
        : scheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      label: locked ? '$label, Pro feature' : label,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: 1.4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: foreground),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
                if (locked) ...[
                  const SizedBox(width: 6),
                  const ProBadge(compact: true),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
