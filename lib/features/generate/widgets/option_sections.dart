import 'package:flutter/material.dart';

import '../../../data/models/generation_options.dart';
import '../../../ui/artwork/artwork_view.dart';
import '../../../ui/widgets/option_chip.dart';
import '../../../ui/widgets/pro_badge.dart';
import '../../../ui/widgets/section_card.dart';
import 'prompt_field.dart';

/// Every option tap goes through one handler so the paywall rule lives in a
/// single place: locked options are tappable, and the tap sells Pro.
typedef OptionTapHandler =
    void Function({
      required bool locked,
      required String label,
      required VoidCallback apply,
    });

class StyleSection extends StatelessWidget {
  const StyleSection({
    required this.options,
    required this.isPro,
    required this.onTap,
    required this.onStyleSelected,
    super.key,
  });

  final GenerationOptions options;
  final bool isPro;
  final OptionTapHandler onTap;
  final ValueChanged<ArtStyle> onStyleSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Style',
      subtitle: options.style.blurb,
      padding: const EdgeInsets.fromLTRB(16, 14, 0, 16),
      trailing: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Text(
          '${ArtStyle.values.length} styles',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      child: SizedBox(
        height: 124,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: 16),
          itemCount: ArtStyle.values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final style = ArtStyle.values[index];
            final locked = style.isPro && !isPro;
            return _StyleTile(
              style: style,
              selected: style == options.style,
              locked: locked,
              onTap: () => onTap(
                locked: locked,
                label: style.label,
                apply: () => onStyleSelected(style),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({
    required this.style,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final ArtStyle style;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 88,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? scheme.primary : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  child: SizedBox(
                    width: 78,
                    height: 78,
                    child: Opacity(
                      opacity: locked ? 0.55 : 1,
                      child: ArtworkView.preview(
                        prompt: style.name,
                        seed: 4200 + style.index * 97,
                        options: GenerationOptions(
                          style: style,
                          creativity: 0.65,
                        ),
                        fillParent: true,
                      ),
                    ),
                  ),
                ),
                if (locked)
                  const Positioned(top: 8, left: 8, child: ProBadge(compact: true)),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: Text(
                style.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.3),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FormatSection extends StatelessWidget {
  const FormatSection({
    required this.options,
    required this.isPro,
    required this.onTap,
    required this.onRatioSelected,
    required this.onQualitySelected,
    super.key,
  });

  final GenerationOptions options;
  final bool isPro;
  final OptionTapHandler onTap;
  final ValueChanged<ImageRatio> onRatioSelected;
  final ValueChanged<QualityLevel> onQualitySelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Format',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ratio in ImageRatio.values)
                OptionChip(
                  label: ratio.label,
                  selected: ratio == options.ratio,
                  locked: ratio.isPro && !isPro,
                  onTap: () => onTap(
                    locked: ratio.isPro && !isPro,
                    label: '${ratio.description} (${ratio.label})',
                    apply: () => onRatioSelected(ratio),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            options.ratio.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Divider(height: 26),
          Text(
            'Quality',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final quality in QualityLevel.values)
                OptionChip(
                  label: quality.label,
                  selected: quality == options.quality,
                  locked: quality.isPro && !isPro,
                  onTap: () => onTap(
                    locked: quality.isPro && !isPro,
                    label: '${quality.label} quality',
                    apply: () => onQualitySelected(quality),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${options.quality.description} · '
            '${options.quality == QualityLevel.standard ? 'about 3s' : options.quality == QualityLevel.high ? 'about 4s' : 'about 5s'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class CreativitySection extends StatelessWidget {
  const CreativitySection({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'Creativity',
      trailing: Text(
        '${(value * 100).round()}%',
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.primary,
        ),
      ),
      child: Column(
        children: [
          Slider(
            value: value,
            onChanged: onChanged,
            divisions: 20,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Close to the prompt',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                'Take liberties',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AdvancedSection extends StatelessWidget {
  const AdvancedSection({
    required this.options,
    required this.isPro,
    required this.onLockedTap,
    required this.onNegativePromptChanged,
    required this.onSeedLockToggled,
    super.key,
  });

  final GenerationOptions options;
  final bool isPro;
  final VoidCallback onLockedTap;
  final ValueChanged<String> onNegativePromptChanged;
  final ValueChanged<bool> onSeedLockToggled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SectionCard(
      title: 'Advanced',
      trailing: isPro ? null : const ProBadge(),
      subtitle: isPro
          ? 'Steer the model and reproduce exact results.'
          : 'Negative prompts and seed control are part of Pro.',
      child: !isPro
          ? _LockedAdvanced(onTap: onLockedTap)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Negative prompt',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                PromptField(
                  value: options.negativePrompt,
                  onChanged: onNegativePromptChanged,
                  hintText: 'blurry, text, extra fingers…',
                  minLines: 1,
                  maxLines: 2,
                ),
                const SizedBox(height: 4),
                SwitchListTile.adaptive(
                  value: options.hasLockedSeed,
                  onChanged: onSeedLockToggled,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Lock seed',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    options.hasLockedSeed
                        ? 'Seed ${options.seed} — same prompt, same image'
                        : 'A new random seed on every run',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _LockedAdvanced extends StatelessWidget {
  const _LockedAdvanced({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Unlock negative prompts and seed lock',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
