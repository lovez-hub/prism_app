import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme.dart';
import '../../core/formatting.dart';
import '../../data/models/app_settings.dart';
import '../../data/repositories/history_repository.dart';
import '../../data/repositories/usage_repository.dart';
import '../../ui/widgets/pro_badge.dart';
import '../../ui/widgets/section_card.dart';
import '../entitlements/entitlements_cubit.dart';
import '../generate/bloc/generate_bloc.dart';
import '../history/history_cubit.dart';
import '../paywall/paywall_page.dart';
import '../paywall/paywall_trigger.dart';
import 'settings_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<SettingsCubit, AppSettings>(
        builder: (context, settings) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
          children: [
            const _SubscriptionCard(),
            const SizedBox(height: 12),
            _AppearanceCard(settings: settings),
            const SizedBox(height: 12),
            _ComposerCard(settings: settings),
            const SizedBox(height: 12),
            const _StorageCard(),
            const SizedBox(height: 12),
            const _AboutCard(),
          ],
        ),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entitlements = context.watch<EntitlementsCubit>().state;

    if (!entitlements.isPro) {
      final used = entitlements.usedToday;
      final limit = entitlements.dailyLimit;
      return Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                overflowAlignment: OverflowBarAlignment.start,
                spacing: 12,
                overflowSpacing: 4,
                children: [
                  Text(
                    'Free plan',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$used of $limit today',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: limit == 0 ? 0 : used / limit,
                  minHeight: 7,
                  backgroundColor: theme.colorScheme.surfaceContainerHigh,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pro unlocks all 8 styles, every aspect ratio, High and Ultra '
                'quality, unlimited images and watermark-free exports.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              _GradientCta(
                label: 'Upgrade to Prism Pro',
                onPressed: () =>
                    showPaywall(context, const PaywallTrigger.general()),
              ),
              Center(
                child: TextButton(
                  onPressed: () async {
                    final cubit = context.read<EntitlementsCubit>();
                    final messenger = ScaffoldMessenger.of(context);
                    final restored = await cubit.restorePurchases();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          restored
                              ? 'Purchase restored'
                              : 'No previous purchase found on this device.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Restore purchase'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final subscription = entitlements.subscription;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.start,
              spacing: 12,
              overflowSpacing: 4,
              children: [
                const ProBadge(label: 'PRISM PRO'),
                Text(
                  subscription.plan!.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Everything unlocked',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subscription.renewsAt == null
                  ? 'Active on this device.'
                  : 'Renews on ${shortDate(subscription.renewsAt!)} · '
                        '${subscription.plan!.price} ${subscription.plan!.period}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _confirmCancel(context),
                child: Text(
                  'Cancel subscription',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final cubit = context.read<EntitlementsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Prism Pro?'),
        content: const Text(
          'Pro styles, ratios and quality levels go back to being locked, and '
          'the daily free limit applies again. Images you already made stay '
          'in your library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Pro'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Cancel Pro',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await cubit.cancelSubscription();
  }
}

class _GradientCta extends StatelessWidget {
  const _GradientCta({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        height: 52,
        decoration: BoxDecoration(
          gradient: AppPalette.proGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Appearance',
      child: SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(
            value: ThemeMode.light,
            label: Text('Light'),
            icon: Icon(Icons.light_mode_rounded, size: 17),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            label: Text('Dark'),
            icon: Icon(Icons.dark_mode_rounded, size: 17),
          ),
        ],
        selected: {settings.themeMode},
        showSelectedIcon: false,
        onSelectionChanged: (value) =>
            context.read<SettingsCubit>().setThemeMode(value.first),
        style: SegmentedButton.styleFrom(
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ComposerCard extends StatelessWidget {
  const _ComposerCard({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return SectionCard(
      title: 'Composer',
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        children: [
          _SettingSwitch(
            title: 'Remember last options',
            subtitle: 'Open the composer with whatever you used last time',
            value: settings.rememberLastOptions,
            onChanged: (value) => cubit.setRememberLastOptions(enabled: value),
          ),
          _SettingSwitch(
            title: 'Save to library',
            subtitle: 'Keep every generated image on this device',
            value: settings.saveToHistory,
            onChanged: (value) => cubit.setSaveToHistory(enabled: value),
          ),
          _SettingSwitch(
            title: 'Haptic feedback',
            subtitle: 'A short tap when a render finishes or fails',
            value: settings.hapticsEnabled,
            onChanged: (value) => cubit.setHaptics(enabled: value),
          ),
        ],
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  const _StorageCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<SettingsCubit>();
    // The count lives in the library, so watch that rather than settings.
    final history = context.watch<HistoryCubit>();
    final count = history.state.items.length;

    return SectionCard(
      title: 'Storage',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count == 0
                ? 'No images saved yet.'
                : '$count ${count == 1 ? 'image' : 'images'} · '
                      '${formatBytes(cubit.storageBytes)} of metadata',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Images are redrawn from their settings instead of being stored as '
            'files, so the library costs almost nothing on disk. '
            'Up to ${HistoryRepository.maxItems} images are kept.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: count == 0
                      ? null
                      : () => _confirm(
                          context,
                          title: 'Clear the library?',
                          body:
                              'All $count images will be removed from this '
                              'device.',
                          action: 'Clear',
                          onConfirmed: cubit.clearHistory,
                        ),
                  child: const Text('Clear library'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _confirm(
                    context,
                    title: 'Reset everything?',
                    body:
                        'Library, subscription, daily usage and preferences go '
                        'back to a fresh install.',
                    action: 'Reset',
                    onConfirmed: () async {
                      if (!context.mounted) return;
                      context.read<GenerateBloc>().add(const GenerateReset());
                      await Future.wait([
                        cubit.resetEverything(),
                        history.resetViewed(),
                      ]);
                    },
                  ),
                  child: const Text('Reset app'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String action,
    required Future<void> Function() onConfirmed,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text('$body This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              action,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await onConfirmed();
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      title: 'About',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Prism 1.0.0 (demo)', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 6),
          Text(
            'Every image is drawn on-device from your prompt and settings. '
            'Nothing is uploaded, no account is needed, and the '
            '${UsageRepository.freeDailyLimit}-a-day limit and subscription '
            'are simulated locally.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile.adaptive(
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.3,
        ),
      ),
    );
  }
}
