import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/app_nav_cubit.dart';
import '../../core/formatting.dart';
import '../../data/models/generation.dart';
import '../../data/models/generation_options.dart';
import '../../ui/artwork/artwork_view.dart';
import '../../ui/widgets/option_chip.dart';
import '../result/result_page.dart';
import 'history_cubit.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          BlocBuilder<HistoryCubit, HistoryState>(
            buildWhen: (previous, current) =>
                previous.isEmpty != current.isEmpty,
            builder: (context, state) => state.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Clear library',
                    onPressed: () => _confirmClear(context),
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: BlocBuilder<HistoryCubit, HistoryState>(
        builder: (context, state) {
          if (state.isEmpty) return const _EmptyLibrary();
          return Column(
            children: [
              _StyleFilterBar(state: state),
              Expanded(
                child: _MasonryGrid(
                  items: state.visibleItems,
                  lastViewedAt: state.lastViewedAt,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final cubit = context.read<HistoryCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear the library?'),
        content: Text(
          'All ${cubit.state.items.length} images will be removed from this '
          'device. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Clear',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await cubit.clearAll();
  }
}

class _StyleFilterBar extends StatelessWidget {
  const _StyleFilterBar({required this.state});

  final HistoryState state;

  @override
  Widget build(BuildContext context) {
    final styles = state.availableStyles;
    // One style in the library means the filter would be a no-op.
    if (styles.length < 2) return const SizedBox(height: 4);

    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          OptionChip(
            label: 'All',
            selected: state.styleFilter == null,
            onTap: () => context.read<HistoryCubit>().filterByStyle(null),
          ),
          for (final style in styles) ...[
            const SizedBox(width: 8),
            OptionChip(
              label: style.label,
              selected: state.styleFilter == style,
              onTap: () => context.read<HistoryCubit>().filterByStyle(style),
            ),
          ],
        ],
      ),
    );
  }
}

/// Two columns that keep each image at its own aspect ratio.
///
/// A regular GridView would force one ratio on every tile, which defeats the
/// point of offering five of them.
class _MasonryGrid extends StatelessWidget {
  const _MasonryGrid({required this.items, required this.lastViewedAt});

  final List<Generation> items;
  final DateTime lastViewedAt;

  @override
  Widget build(BuildContext context) {
    final left = <Generation>[];
    final right = <Generation>[];
    var leftHeight = 0.0;
    var rightHeight = 0.0;
    for (final item in items) {
      // Shorter column wins, so tall "story" images do not stack up on one side.
      final height = 1 / item.options.ratio.value;
      if (leftHeight <= rightHeight) {
        left.add(item);
        leftHeight += height;
      } else {
        right.add(item);
        rightHeight += height;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Column(items: left, lastViewedAt: lastViewedAt),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Column(items: right, lastViewedAt: lastViewedAt),
          ),
        ],
      ),
    );
  }
}

class _Column extends StatelessWidget {
  const _Column({required this.items, required this.lastViewedAt});

  final List<Generation> items;
  final DateTime lastViewedAt;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LibraryTile(
              generation: item,
              isNew: item.createdAt.isAfter(lastViewedAt),
            ),
          ),
      ],
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({required this.generation, required this.isNew});

  final Generation generation;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultPage(generation: generation),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Hero(
                tag: 'artwork-${generation.id}',
                child: ArtworkView(generation: generation, borderRadius: 16),
              ),
              if (isNew)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: theme.colorScheme.shadow.withValues(
                            alpha: 0.25,
                          ),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'NEW',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            generation.prompt,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          Text(
            '${generation.options.style.label} · '
            '${relativeTime(generation.createdAt)}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 132,
              height: 132,
              child: Stack(
                children: [
                  for (var i = 0; i < 3; i++)
                    Positioned(
                      left: i * 22.0,
                      top: i * 12.0,
                      child: Transform.rotate(
                        angle: (i - 1) * 0.13,
                        child: Opacity(
                          opacity: 0.35 + i * 0.25,
                          child: SizedBox(
                            width: 78,
                            height: 78,
                            child: ArtworkView.preview(
                              prompt: 'empty-state-$i',
                              seed: 77 + i * 401,
                              options: GenerationOptions(
                                style: ArtStyle.values[i * 3],
                                creativity: 0.7,
                              ),
                              borderRadius: 14,
                              fillParent: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text(
              'Nothing here yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Images you generate are saved to this device and stay here '
              'between launches.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () =>
                  context.read<AppNavCubit>().select(AppNavCubit.composer),
              icon: const Icon(Icons.auto_awesome_rounded, size: 19),
              label: const Text('Create your first image'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
