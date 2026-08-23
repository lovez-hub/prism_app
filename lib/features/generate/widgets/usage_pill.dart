import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../ui/widgets/pro_badge.dart';

/// Always-visible reminder of what the current tier gives you. For free users
/// it doubles as the softest paywall entry point in the app.
class UsagePill extends StatelessWidget {
  const UsagePill({
    required this.isPro,
    required this.remainingToday,
    required this.onTap,
    super.key,
  });

  final bool isPro;
  final int remainingToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (isPro) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: AppPalette.proGradient,
          borderRadius: BorderRadius.circular(30),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.all_inclusive_rounded, size: 14, color: Colors.white),
            SizedBox(width: 5),
            Text(
              'Unlimited',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final exhausted = remainingToday == 0;
    return Material(
      color: exhausted
          ? scheme.errorContainer.withValues(alpha: 0.55)
          : scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                exhausted ? 'No images left today' : '$remainingToday left today',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: exhausted ? scheme.onErrorContainer : scheme.onSurface,
                ),
              ),
              const SizedBox(width: 6),
              const ProBadge(compact: true, label: 'GET PRO'),
            ],
          ),
        ),
      ),
    );
  }
}
