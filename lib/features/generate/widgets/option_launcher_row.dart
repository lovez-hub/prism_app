import 'package:flutter/material.dart';

import '../../../data/models/generation_options.dart';

/// Entry points into the Style and Format sheets. Creativity and Advanced
/// live behind the Prompt card's overflow menu instead — four cards of
/// roughly equal weight made the two options someone reaches for constantly
/// (style, format) compete for attention with the two reached for rarely.
class OptionLauncherRow extends StatelessWidget {
  const OptionLauncherRow({
    required this.options,
    required this.onStyleTap,
    required this.onFormatTap,
    super.key,
  });

  final GenerationOptions options;
  final VoidCallback onStyleTap;
  final VoidCallback onFormatTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _LauncherChip(
            icon: Icons.palette_outlined,
            title: 'Style',
            value: options.style.label,
            onTap: onStyleTap,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _LauncherChip(
            icon: Icons.crop_outlined,
            title: 'Format',
            value: '${options.ratio.label} · ${options.quality.label}',
            onTap: onFormatTap,
          ),
        ),
      ],
    );
  }
}

class _LauncherChip extends StatelessWidget {
  const _LauncherChip({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: scheme.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
