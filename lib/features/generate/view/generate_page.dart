import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../ui/widgets/pro_badge.dart';
import '../../../ui/widgets/section_card.dart';
import '../../history/history_cubit.dart';
import '../../paywall/paywall_page.dart';
import '../../paywall/paywall_trigger.dart';
import '../../result/result_page.dart';
import '../../settings/settings_cubit.dart';
import '../bloc/generate_bloc.dart';
import '../widgets/generation_canvas.dart';
import '../widgets/option_launcher_row.dart';
import '../widgets/option_sections.dart';
import '../widgets/prompt_field.dart';
import '../widgets/usage_pill.dart';

class GeneratePage extends StatelessWidget {
  const GeneratePage({super.key});

  static const _surprisePrompts = [
    'Neon ramen stall on a rainy Tokyo street',
    'Lighthouse in a storm, long exposure',
    'Paper crane city at dusk',
    'Astronaut made of stained glass',
    'Terraced rice fields at sunrise',
    'Vintage race car cutting through fog',
    'Library grown inside a hollow tree',
    'Desert highway under a violet aurora',
  ];

  @override
  Widget build(BuildContext context) {
    return BlocListener<GenerateBloc, GenerateState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatusChanged,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create'),
          actions: [
            BlocBuilder<GenerateBloc, GenerateState>(
              buildWhen: (previous, current) =>
                  previous.isPro != current.isPro ||
                  previous.remainingToday != current.remainingToday,
              builder: (context, state) => UsagePill(
                isPro: state.isPro,
                remainingToday: state.remainingToday,
                onTap: () =>
                    showPaywall(context, const PaywallTrigger.general()),
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
        // Tapping empty space is how most people expect to dismiss the
        // keyboard — Flutter doesn't do this on its own.
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.opaque,
          child: const _ComposerBody(),
        ),
      ),
    );
  }

  Future<void> _onStatusChanged(
    BuildContext context,
    GenerateState state,
  ) async {
    final haptics = context.read<SettingsCubit>().state.hapticsEnabled;
    switch (state.status) {
      case GenerateStatus.success:
        if (haptics) HapticFeedback.mediumImpact();
      case GenerateStatus.failure:
        if (haptics) HapticFeedback.heavyImpact();
      case GenerateStatus.quotaBlocked:
        final bloc = context.read<GenerateBloc>();
        final purchased = await showPaywall(
          context,
          const PaywallTrigger.quota(),
        );
        // The user was interrupted mid-action: finish it for them.
        if (!context.mounted || bloc.isClosed) return;
        bloc.add(
          purchased
              ? const GenerateRequested()
              : const GenerateQuotaAcknowledged(),
        );
      case GenerateStatus.idle:
      case GenerateStatus.generating:
        break;
    }
  }
}

class _ComposerBody extends StatelessWidget {
  const _ComposerBody();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GenerateBloc>();

    return BlocBuilder<GenerateBloc, GenerateState>(
      builder: (context, state) {
        void handleOptionTap({
          required bool locked,
          required String label,
          required VoidCallback apply,
        }) => _guarded(context, locked: locked, label: label, apply: apply);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            GenerationCanvas(
              state: state,
              onRetry: () => bloc.add(const GenerateRequested()),
              onOpenResult: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ResultPage(generation: state.result!),
                ),
              ),
              onExampleTap: (value) => bloc.add(GeneratePromptChanged(value)),
            ),
            if (state.saveFailed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Some changes could not be saved. They may be lost when you close Prism.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (state.status == GenerateStatus.success && state.result != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _ResultActions(state: state),
              ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Prompt',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SurpriseMeChip(
                    onTap: () => bloc.add(
                      GeneratePromptChanged(
                        GeneratePage._surprisePrompts[Random().nextInt(
                          GeneratePage._surprisePrompts.length,
                        )],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _MoreOptionsButton(
                    creativityValue:
                        '${(state.options.creativity * 100).round()}%',
                    advancedLocked: !state.isPro,
                    advancedValue:
                        (state.options.negativePrompt.trim().isNotEmpty ||
                            state.options.hasLockedSeed)
                        ? 'In use'
                        : 'Off',
                    onCreativityTap: () => _showOptionSheet(
                      context,
                      (context, state) => CreativitySection(
                        value: state.options.creativity,
                        onChanged: (value) =>
                            bloc.add(GenerateCreativityChanged(value)),
                      ),
                    ),
                    onAdvancedTap: () => _showOptionSheet(
                      context,
                      (context, state) => AdvancedSection(
                        options: state.options,
                        isPro: state.isPro,
                        onLockedTap: () => _guarded(
                          context,
                          locked: true,
                          label: 'Advanced controls',
                          apply: () {},
                        ),
                        onNegativePromptChanged: (value) =>
                            bloc.add(GenerateNegativePromptChanged(value)),
                        onSeedLockToggled: (locked) =>
                            bloc.add(GenerateSeedLockToggled(locked: locked)),
                      ),
                    ),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PromptField(
                    value: state.prompt,
                    onChanged: (value) =>
                        bloc.add(GeneratePromptChanged(value)),
                    hintText:
                        'A quiet harbour at dawn, soft fog, wooden boats…',
                    maxLength: 320,
                  ),
                  const SizedBox(height: 12),
                  const _GenerateButton(),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OptionLauncherRow(
              options: state.options,
              onStyleTap: () => _showOptionSheet(
                context,
                (context, state) => StyleSection(
                  options: state.options,
                  isPro: state.isPro,
                  onTap: handleOptionTap,
                  onStyleSelected: (style) =>
                      bloc.add(GenerateStyleSelected(style)),
                ),
              ),
              onFormatTap: () => _showOptionSheet(
                context,
                (context, state) => FormatSection(
                  options: state.options,
                  isPro: state.isPro,
                  onTap: handleOptionTap,
                  onRatioSelected: (ratio) =>
                      bloc.add(GenerateRatioSelected(ratio)),
                  onQualitySelected: (quality) =>
                      bloc.add(GenerateQualitySelected(quality)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Opens [builder]'s content as a sheet on the app's root navigator, above
  /// the outer Scaffold — which is what puts it above the floating tab dock
  /// too, rather than tucked behind it. The content stays reactive to the
  /// bloc via its own [BlocBuilder] since the sheet is built once up front.
  static Future<void> _showOptionSheet(
    BuildContext context,
    Widget Function(BuildContext context, GenerateState state) builder,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _OptionSheet(
        child: BlocBuilder<GenerateBloc, GenerateState>(
          bloc: context.read<GenerateBloc>(),
          builder: builder,
        ),
      ),
    );
  }

  /// Locked options are not disabled — tapping one opens the paywall, and a
  /// successful purchase applies the option the user actually wanted.
  static Future<void> _guarded(
    BuildContext context, {
    required bool locked,
    required String label,
    required VoidCallback apply,
  }) async {
    if (!locked) {
      apply();
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final purchased = await showPaywall(context, PaywallTrigger.option(label));
    if (!purchased) return;
    apply();
    messenger.showSnackBar(
      SnackBar(content: Text('Pro unlocked · $label applied')),
    );
  }
}

class _ResultActions extends StatelessWidget {
  const _ResultActions({required this.state});

  final GenerateState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GenerateBloc>();
    final result = state.result!;
    final saved = context.select(
      (HistoryCubit cubit) =>
          cubit.state.items.any((item) => item.id == result.id),
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => bloc.add(const GenerateRequested()),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Regenerate'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ResultPage(generation: result),
                  ),
                ),
                icon: const Icon(Icons.info_outline_rounded, size: 18),
                label: const Text('Details'),
              ),
            ),
          ],
        ),
        if (result.watermarked)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _WatermarkRow(
              isPro: state.isPro,
              onRemove: () => bloc.add(const GenerateWatermarkRemoved()),
            ),
          ),
        if (!saved)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'This image was not saved to your library.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _WatermarkRow extends StatelessWidget {
  const _WatermarkRow({required this.isPro, required this.onRemove});

  final bool isPro;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          if (isPro) {
            onRemove();
            return;
          }
          final messenger = ScaffoldMessenger.of(context);
          final purchased = await showPaywall(
            context,
            const PaywallTrigger.watermark(),
          );
          if (!purchased) return;
          onRemove();
          messenger.showSnackBar(
            const SnackBar(content: Text('Watermark removed')),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(
                Icons.water_drop_outlined,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isPro
                      ? 'Remove the watermark from this image'
                      : 'Watermarked · remove it with Pro',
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

/// The composer's one primary action, anchored right under the prompt it
/// acts on rather than pinned to the screen edge or the tab dock.
class _GenerateButton extends StatelessWidget {
  const _GenerateButton();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GenerateBloc>().state;
    final bloc = context.read<GenerateBloc>();

    if (state.isBusy) {
      return OutlinedButton.icon(
        onPressed: () => bloc.add(const GenerateCancelled()),
        icon: const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: const Text('Cancel generation'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
      );
    }

    return FilledButton.icon(
      onPressed: state.canSubmit
          ? () {
              FocusScope.of(context).unfocus();
              bloc.add(const GenerateRequested());
            }
          : null,
      icon: const Icon(Icons.auto_awesome_rounded, size: 19),
      label: Text(state.result != null ? 'Generate again' : 'Generate'),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
    );
  }
}

/// Overflow entry point for the two options reached for rarely — Creativity
/// and Advanced. A tinted circular "···" button that pops a small menu
/// rather than two more launcher cards competing with Style and Format.
class _MoreOptionsButton extends StatelessWidget {
  const _MoreOptionsButton({
    required this.creativityValue,
    required this.advancedValue,
    required this.advancedLocked,
    required this.onCreativityTap,
    required this.onAdvancedTap,
  });

  final String creativityValue;
  final String advancedValue;
  final bool advancedLocked;
  final VoidCallback onCreativityTap;
  final VoidCallback onAdvancedTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More options',
      onSelected: (action) => action(),
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: onCreativityTap,
          child: _MoreOptionsRow(
            icon: Icons.tune_rounded,
            label: 'Creativity',
            value: creativityValue,
          ),
        ),
        PopupMenuItem(
          value: onAdvancedTap,
          child: _MoreOptionsRow(
            icon: Icons.settings_suggest_outlined,
            label: 'Advanced',
            value: advancedValue,
            locked: advancedLocked,
          ),
        ),
      ],
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.more_horiz_rounded, color: scheme.primary, size: 20),
      ),
    );
  }
}

class _MoreOptionsRow extends StatelessWidget {
  const _MoreOptionsRow({
    required this.icon,
    required this.label,
    required this.value,
    this.locked = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 19, color: scheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const Spacer(),
        if (locked)
          const ProBadge(compact: true)
        else
          Text(
            value,
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
      ],
    );
  }
}

/// A tinted pill instead of a plain text button — matches the chip language
/// used everywhere else in the composer (options, badges, the usage pill)
/// rather than reading as an ordinary link.
class _SurpriseMeChip extends StatelessWidget {
  const _SurpriseMeChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primary.withValues(alpha: 0.1),
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shuffle_rounded, size: 15, color: scheme.primary),
              const SizedBox(width: 5),
              Text(
                'Surprise me',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shell for every option sheet: rounded top corners, a drag handle, a cap
/// on how tall it can get, and room for the keyboard when the sheet holds a
/// text field (Advanced's negative prompt).
class _OptionSheet extends StatelessWidget {
  const _OptionSheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              behavior: HitTestBehavior.opaque,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
