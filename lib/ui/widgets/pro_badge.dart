import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// The one visual marker for "this is behind the paywall". Used on chips, in
/// settings, and on the paywall itself so the boundary is always the same.
class ProBadge extends StatelessWidget {
  const ProBadge({this.compact = false, this.label = 'PRO', super.key});

  final bool compact;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 8,
        vertical: compact ? 1.5 : 3,
      ),
      decoration: BoxDecoration(
        gradient: AppPalette.proGradient,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: compact ? 8.5 : 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          color: Colors.white,
        ),
      ),
    );
  }
}
