import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/local/preferences_store.dart';
import '../data/models/app_settings.dart';
import '../data/repositories/history_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/subscription_repository.dart';
import '../data/repositories/usage_repository.dart';
import '../data/services/mock_image_generator.dart';
import '../features/entitlements/entitlements_cubit.dart';
import '../features/generate/bloc/generate_bloc.dart';
import '../features/history/history_cubit.dart';
import '../features/settings/settings_cubit.dart';
import 'app_nav_cubit.dart';
import 'home_shell.dart';
import 'splash_page.dart';
import 'theme.dart';

/// Composition root. Repositories are created once and shared; blocs are
/// app-scoped because all three tabs stay alive in an [IndexedStack].
class PrismApp extends StatelessWidget {
  const PrismApp({required this.store, this.generator, super.key});

  final PreferencesStore store;
  final MockImageGenerator? generator;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => store),
        RepositoryProvider(create: (_) => generator ?? MockImageGenerator()),
        RepositoryProvider(create: (_) => HistoryRepository(store)),
        RepositoryProvider(create: (_) => SettingsRepository(store)),
        RepositoryProvider(create: (_) => SubscriptionRepository(store)),
        RepositoryProvider(create: (_) => UsageRepository(store)),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AppNavCubit()),
          BlocProvider(
            create: (context) => EntitlementsCubit(
              subscriptions: context.read<SubscriptionRepository>(),
              usage: context.read<UsageRepository>(),
            ),
          ),
          BlocProvider(
            create: (context) => HistoryCubit(
              context.read<HistoryRepository>(),
              context.read<PreferencesStore>(),
            ),
          ),
          BlocProvider(
            create: (context) => SettingsCubit(
              settings: context.read<SettingsRepository>(),
              history: context.read<HistoryRepository>(),
              subscriptions: context.read<SubscriptionRepository>(),
              usage: context.read<UsageRepository>(),
              store: context.read<PreferencesStore>(),
            ),
          ),
          BlocProvider(
            create: (context) => GenerateBloc(
              generator: context.read<MockImageGenerator>(),
              history: context.read<HistoryRepository>(),
              settings: context.read<SettingsRepository>(),
              subscriptions: context.read<SubscriptionRepository>(),
              usage: context.read<UsageRepository>(),
            ),
          ),
        ],
        child: BlocBuilder<SettingsCubit, AppSettings>(
          buildWhen: (previous, current) =>
              previous.themeMode != current.themeMode,
          builder: (context, settings) => MaterialApp(
            title: 'Prism',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: settings.themeMode,
            home: const SplashGate(child: HomeShell()),
          ),
        ),
      ),
    );
  }
}
