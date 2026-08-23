import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/generate/view/generate_page.dart';
import '../features/history/history_cubit.dart';
import '../features/history/history_page.dart';
import '../features/settings/settings_page.dart';
import 'app_nav_cubit.dart';
import 'home_tab_bar.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final index = context.watch<AppNavCubit>().state;
    // Badge the library tab with what's unseen, not the total — a count that
    // never goes away regardless of how much you've looked at teaches
    // nothing.
    final unseenCount = context.select(
      (HistoryCubit cubit) => cubit.state.unseenCount,
    );

    return BlocListener<AppNavCubit, int>(
      // Marking "viewed" on the way OUT (rather than on arrival) means the
      // "new" markers on individual images stay visible for the whole time
      // the user is actually looking at the library, and only clear once
      // they've moved on.
      listenWhen: (previous, current) =>
          previous == AppNavCubit.library && current != AppNavCubit.library,
      listener: (context, state) => context.read<HistoryCubit>().markViewed(),
      child: Scaffold(
        // Without this, the body stops above the dock's reserved slot, and
        // that empty slot paints as a flat scaffoldBackgroundColor rectangle
        // — which reads as an opaque black panel behind the dock instead of
        // the dock floating over real scrolled content.
        extendBody: true,
        body: IndexedStack(
          index: index,
          children: const [GeneratePage(), HistoryPage(), SettingsPage()],
        ),
        bottomNavigationBar: HomeTabBar(
          index: index,
          onSelect: context.read<AppNavCubit>().select,
          libraryBadgeCount: unseenCount,
        ),
      ),
    );
  }
}
