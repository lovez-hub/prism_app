import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme.dart';
import '../../data/models/subscription.dart';
import '../../data/repositories/subscription_repository.dart';
import 'paywall_cubit.dart';
import 'paywall_trigger.dart';

/// Opens the paywall. Resolves to `true` when the user ends up subscribed.
Future<bool> showPaywall(BuildContext context, PaywallTrigger trigger) async {
  final result = await Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BlocProvider(
        create: (_) => PaywallCubit(context.read<SubscriptionRepository>()),
        child: PaywallPage(trigger: trigger),
      ),
    ),
  );
  return result ?? false;
}

class PaywallPage extends StatelessWidget {
  const PaywallPage({required this.trigger, super.key});

  final PaywallTrigger trigger;

  static const _benefits = <(IconData, String, String)>[
    (
      Icons.auto_awesome_rounded,
      'All 8 styles',
      'Cinematic, 3D Render, Watercolour and Neon Noir',
    ),
    (
      Icons.crop_rounded,
      'Every aspect ratio',
      'Widescreen, story and landscape formats',
    ),
    (
      Icons.hd_rounded,
      'High and Ultra quality',
      'Up to 4K with far more detail per image',
    ),
    (
      Icons.all_inclusive_rounded,
      'Unlimited images',
      'No daily cap, no waiting for tomorrow',
    ),
    (
      Icons.tune_rounded,
      'Negative prompts & seed lock',
      'Steer the model and reproduce a result exactly',
    ),
    (
      Icons.water_drop_outlined,
      'No watermark',
      'Clean exports on everything you make',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final working = context.select(
      (PaywallCubit cubit) => cubit.state.isWorking,
    );
    return BlocListener<PaywallCubit, PaywallState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) async {
        if (state.status != PurchaseStatus.succeeded) return;
        // Let the success state land before handing control back.
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (context.mounted && ModalRoute.isCurrentOf(context) == true) {
          Navigator.of(context).pop(true);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _Hero(trigger: trigger)),
                  SliverList.separated(
                    itemCount: _benefits.length,
                    separatorBuilder: (_, _) => const SizedBox.shrink(),
                    itemBuilder: (context, index) {
                      final (icon, title, subtitle) = _benefits[index];
                      return _BenefitRow(
                        icon: icon,
                        title: title,
                        subtitle: subtitle,
                      );
                    },
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  const SliverToBoxAdapter(child: _PlanPicker()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                      child: Text(
                        'This is a demo build. Nothing is charged and no payment '
                        'details are collected — the subscription lives on this '
                        'device only.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 180)),
                ],
              ),
            ),
            const Align(
              alignment: Alignment.bottomCenter,
              child: _PurchaseBar(),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 4,
              right: 8,
              child: IconButton(
                onPressed: working
                    ? null
                    : () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Close',
              ),
            ),
            const _SuccessOverlay(),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.trigger});

  final PaywallTrigger trigger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: AppPalette.proGradient,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text(
              'PRISM PRO',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            trigger.title,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            trigger.subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanPicker extends StatelessWidget {
  const _PlanPicker();

  @override
  Widget build(BuildContext context) {
    final selected = context.select((PaywallCubit c) => c.state.selectedPlan);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final plan in PlanId.values) ...[
            Expanded(
              child: _PlanCard(
                plan: plan,
                selected: plan == selected,
                onTap: () => context.read<PaywallCubit>().selectPlan(plan),
              ),
            ),
            if (plan != PlanId.values.last) const SizedBox(width: 12),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final PlanId plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.1)
              : scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.start,
              spacing: 6,
              overflowSpacing: 4,
              children: [
                Text(
                  plan.label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (plan.badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppPalette.proGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      plan.badge!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              plan.price,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
            Text(
              plan.period,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseBar extends StatelessWidget {
  const _PurchaseBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<PaywallCubit>().state;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.paddingOf(context).bottom + 6,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.message != null) ...[
            Text(
              state.message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 10),
          ],
          _GradientButton(
            onPressed: state.isWorking
                ? null
                : () => context.read<PaywallCubit>().purchase(),
            child: state.status == PurchaseStatus.purchasing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Start Pro — ${state.selectedPlan.price} '
                    '${state.selectedPlan.period}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          TextButton(
            onPressed: state.isWorking
                ? null
                : () => context.read<PaywallCubit>().restore(),
            child: Text(
              state.status == PurchaseStatus.restoring
                  ? 'Checking…'
                  : 'Restore purchase',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.child, this.onPressed});

  final Widget child;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.75 : 1,
      child: Material(
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 56,
          decoration: BoxDecoration(
            gradient: AppPalette.proGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(16),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _SuccessOverlay extends StatelessWidget {
  const _SuccessOverlay();

  @override
  Widget build(BuildContext context) {
    final succeeded = context.select(
      (PaywallCubit c) => c.state.status == PurchaseStatus.succeeded,
    );
    final theme = Theme.of(context);

    return IgnorePointer(
      ignoring: !succeeded,
      child: AnimatedOpacity(
        opacity: succeeded ? 1 : 0,
        duration: const Duration(milliseconds: 260),
        child: Container(
          color: theme.colorScheme.surface,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: const BoxDecoration(
                    gradient: AppPalette.proGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  "You're Pro",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Everything is unlocked.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
