import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/app_nav_cubit.dart';
import '../../core/formatting.dart';
import '../../data/models/generation.dart';
import '../../ui/artwork/artwork_view.dart';
import '../../ui/widgets/section_card.dart';
import '../generate/bloc/generate_bloc.dart';
import '../history/history_cubit.dart';
import '../paywall/paywall_page.dart';
import '../paywall/paywall_trigger.dart';

/// Full view of a single image, reachable from the composer and the library.
class ResultPage extends StatelessWidget {
  const ResultPage({required this.generation, super.key});

  final Generation generation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The library is the source of truth once an image is saved, so the page
    // re-reads it and stays correct after a watermark removal or a delete.
    final saved = context.select(
      (HistoryCubit cubit) => cubit.state.items
          .where((item) => item.id == generation.id)
          .firstOrNull,
    );
    final current = context.select((GenerateBloc bloc) => bloc.state.result);
    final live =
        saved ?? (current?.id == generation.id ? current! : generation);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Image'),
        actions: [
          IconButton(
            tooltip: 'Copy prompt',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: live.prompt));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Prompt copied')));
            },
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: () => _confirmDelete(context, live, saved != null),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Hero(
            tag: 'artwork-${live.id}',
            child: ArtworkView(generation: live, borderRadius: 24),
          ),
          const SizedBox(height: 18),
          Text(
            live.prompt,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${shortDate(live.createdAt)} · ${clockTime(live.createdAt)} · '
            'rendered in ${formatSeconds(live.renderMillis)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          if (live.watermarked) ...[
            _WatermarkCard(generation: live, saved: saved != null),
            const SizedBox(height: 12),
          ],
          SectionCard(
            title: 'Settings used',
            child: Column(
              children: [
                _DetailRow(label: 'Style', value: live.options.style.label),
                _DetailRow(
                  label: 'Format',
                  value:
                      '${live.options.ratio.label} · ${live.options.ratio.description}',
                ),
                _DetailRow(label: 'Quality', value: live.options.quality.label),
                _DetailRow(
                  label: 'Creativity',
                  value: '${(live.options.creativity * 100).round()}%',
                ),
                _DetailRow(label: 'Seed', value: '${live.seed}'),
                if (live.options.negativePrompt.trim().isNotEmpty)
                  _DetailRow(
                    label: 'Negative',
                    value: live.options.negativePrompt,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              context.read<GenerateBloc>().add(GenerateTemplateApplied(live));
              context.read<AppNavCubit>().select(AppNavCubit.composer);
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            icon: const Icon(Icons.tune_rounded, size: 19),
            label: const Text('Use these settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    Generation item,
    bool saved,
  ) async {
    final composer = context.read<GenerateBloc>();
    final cubit = context.read<HistoryCubit>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this image?'),
        content: Text(
          saved
              ? 'It will be removed from your library. This cannot be undone.'
              : 'This image was not saved. Deleting it will clear the current result.',
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (saved) {
      await cubit.delete(item.id);
    } else if (composer.state.result?.id == item.id) {
      composer.add(const GenerateResultDismissed());
    }
    if (context.mounted) navigator.pop();
  }
}

class _WatermarkCard extends StatelessWidget {
  const _WatermarkCard({required this.generation, required this.saved});

  final bool saved;

  final Generation generation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPro = context.select((GenerateBloc bloc) => bloc.state.isPro);

    return SectionCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(
            Icons.water_drop_outlined,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isPro
                  ? 'This image still carries the free-tier watermark.'
                  : 'Free images carry a watermark.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: () async {
              final cubit = context.read<HistoryCubit>();
              final messenger = ScaffoldMessenger.of(context);
              if (!isPro) {
                final purchased = await showPaywall(
                  context,
                  const PaywallTrigger.watermark(),
                );
                if (!purchased) return;
              }
              if (!context.mounted) return;
              final composer = context.read<GenerateBloc>();
              if (saved) {
                await cubit.removeWatermark(generation.id);
              } else if (composer.state.result?.id == generation.id) {
                composer.add(const GenerateWatermarkRemoved());
              } else {
                return;
              }
              if (!context.mounted) return;
              messenger.showSnackBar(
                const SnackBar(content: Text('Watermark removed')),
              );
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
