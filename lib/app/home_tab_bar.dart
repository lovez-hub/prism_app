import 'package:flutter/material.dart';

import '../ui/widgets/nav_icons.dart';

/// Floating tab dock: a compact, centred pill sized to its content rather
/// than stretched edge to edge — closer to a dock than a bar, on the same
/// elevated-surface tone as every other card in the app (light in the light
/// theme, dark in the dark theme) so it reads as part of the UI. The active
/// tab gets its own coloured pill, and its name slides out to the right of
/// the icon rather than fading in underneath it.
class HomeTabBar extends StatelessWidget {
  const HomeTabBar({
    required this.index,
    required this.onSelect,
    required this.libraryBadgeCount,
    super.key,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final int libraryBadgeCount;

  static final List<(Widget Function(Color color), String)> _items = [
    (
      (color) => WandSparkleIcon(color: color, size: 23),
      'Create',
    ),
    (
      (color) => LibrarySparkleIcon(color: color, size: 23),
      'Library',
    ),
    (
      (color) => SettingsSparkleIcon(color: color, size: 23),
      'Settings',
    ),
  ];

  static const _pillHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 0),
      // Scaffold gives bottomNavigationBar loose constraints up to the full
      // screen height, and a bare Center expands to fill those — which
      // would squeeze the page body to nothing. Column+min sizes to its
      // child instead, while its default centred crossAxisAlignment still
      // centres the dock horizontally.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            explicitChildNodes: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: scheme.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < _items.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      _TabPill(
                        iconBuilder: _items[i].$1,
                        label: _items[i].$2,
                        selected: i == index,
                        badgeCount: i == 1 ? libraryBadgeCount : 0,
                        onTap: () => onSelect(i),
                        scheme: scheme,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.iconBuilder,
    required this.label,
    required this.selected,
    required this.badgeCount,
    required this.onTap,
    required this.scheme,
  });

  final Widget Function(Color color) iconBuilder;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;
  final ColorScheme scheme;

  static const _duration = Duration(milliseconds: 300);
  static const _curve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    final color = selected ? scheme.onPrimary : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: badgeCount > 0 ? '$label, $badgeCount new' : label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(HomeTabBar._pillHeight / 2),
          child: AnimatedContainer(
            duration: _duration,
            curve: _curve,
            height: HomeTabBar._pillHeight,
            padding: EdgeInsets.symmetric(horizontal: selected ? 19 : 15),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(HomeTabBar._pillHeight / 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Badge(
                  isLabelVisible: badgeCount > 0,
                  label: Text('$badgeCount'),
                  backgroundColor: scheme.error,
                  textColor: scheme.onError,
                  alignment: const AlignmentDirectional(1.3, -0.7),
                  child: iconBuilder(color),
                ),
                // Clipped so the label's width animates in as a reveal that
                // pushes out to the right, instead of just fading in place.
                ClipRect(
                  child: AnimatedSize(
                    duration: _duration,
                    curve: _curve,
                    alignment: Alignment.centerLeft,
                    child: AnimatedOpacity(
                      duration: _duration * 0.7,
                      curve: Curves.easeOut,
                      opacity: selected ? 1 : 0,
                      child: selected
                          ? Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.1,
                                  color: scheme.onPrimary,
                                ),
                              ),
                            )
                          : const SizedBox(height: HomeTabBar._pillHeight),
                    ),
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
