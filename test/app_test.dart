import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/app/app.dart';
import 'package:test_app/app/home_tab_bar.dart';
import 'package:test_app/data/local/preferences_store.dart';
import 'package:test_app/data/repositories/history_repository.dart';
import 'package:test_app/data/repositories/settings_repository.dart';
import 'package:test_app/data/repositories/subscription_repository.dart';
import 'package:test_app/data/repositories/usage_repository.dart';
import 'package:test_app/data/services/mock_image_generator.dart';
import 'package:test_app/features/generate/bloc/generate_bloc.dart';
import 'package:test_app/features/generate/view/generate_page.dart';

Future<PreferencesStore> launch(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
  Completer<void>? historyWrite,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({});
  final store = historyWrite == null
      ? await PreferencesStore.open()
      : _PendingHistoryStore(
          await SharedPreferences.getInstance(),
          historyWrite,
        );
  await tester.pumpWidget(
    PrismApp(
      store: store,
      generator: MockImageGenerator(simulateFailures: false),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return store;
}

Finder tab(String label) => find.descendant(
  of: find.byType(HomeTabBar),
  matching: find.bySemanticsLabel(RegExp('^$label')),
);

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  testWidgets('a cancelled request spends no credit and opens no result', (
    tester,
  ) async {
    final store = await launch(tester);
    await tester.enterText(find.byType(TextField).first, 'A coastal village');
    await tester.pump();
    await tester.ensureVisible(find.text('Generate'));
    await tester.tap(find.text('Generate'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Cancel generation'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Generate'), findsOneWidget);
    expect(HistoryRepository(store).items, isEmpty);
    expect(UsageRepository(store).usedToday(), 0);
  }, variant: ios);

  testWidgets('a reset clears unsaved work and invalidates a running request', (
    tester,
  ) async {
    final store = await launch(tester);
    final bloc = tester.element(find.byType(GeneratePage)).read<GenerateBloc>();
    await tester.tap(tab('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Reset app'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Reset app'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset app'));
    await tester.pumpAndSettle();
    bloc
      ..add(const GeneratePromptChanged('A forgotten landscape'))
      ..add(const GenerateRequested());
    await tester.pump();
    expect(bloc.state.isBusy, isTrue);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    await tester.tap(tab('Create'));
    await tester.pumpAndSettle();
    expect(bloc.state, const GenerateState());
    expect(HistoryRepository(store).items, isEmpty);
    expect(UsageRepository(store).usedToday(), 0);
  }, variant: ios);

  Future<GenerateBloc> completeRender(
    WidgetTester tester, {
    required bool save,
  }) async {
    final context = tester.element(find.byType(GeneratePage));
    final settings = context.read<SettingsRepository>();
    await settings.save(settings.current.copyWith(saveToHistory: save));
    final bloc = context.read<GenerateBloc>();
    await tester.enterText(find.byType(TextField).first, 'A paper lantern');
    await tester.pump();
    await tester.ensureVisible(find.text('Generate'));
    await tester.pump();
    await tester.tap(find.text('Generate'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(bloc.state.status, GenerateStatus.success);
    return bloc;
  }

  testWidgets('a late cancellation cannot hide an already billed result', (
    tester,
  ) async {
    final write = Completer<void>();
    final store = await launch(tester, historyWrite: write);
    final bloc = tester.element(find.byType(GeneratePage)).read<GenerateBloc>();
    bloc
      ..add(const GeneratePromptChanged('A paper lantern'))
      ..add(const GenerateRequested());
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(UsageRepository(store).usedToday(), 1);
    bloc.add(const GenerateCancelled());
    await tester.pump();
    final pending = bloc.state;
    write.complete();
    await tester.pumpAndSettle();
    expect(pending.status, GenerateStatus.success);
    expect(bloc.state.result, HistoryRepository(store).items.single);
    expect(UsageRepository(store).usedToday(), 1);
  }, variant: ios);

  testWidgets(
    'a failed history write leaves the result usable with a warning',
    (tester) async {
      final write = Completer<void>();
      final store = await launch(tester, historyWrite: write);
      final bloc = tester
          .element(find.byType(GeneratePage))
          .read<GenerateBloc>();
      bloc
        ..add(const GeneratePromptChanged('A paper lantern'))
        ..add(const GenerateRequested());
      await tester.pump();
      await tester.pump(const Duration(seconds: 6));
      write.completeError(Exception('storage unavailable'));
      await tester.pumpAndSettle();
      expect(bloc.state.status, GenerateStatus.success);
      expect(find.text('Details'), findsOneWidget);
      expect(find.textContaining('could not be saved'), findsOneWidget);
      expect(HistoryRepository(store).items, isEmpty);
      expect(UsageRepository(store).usedToday(), 1);
      bloc.add(const GenerateResultDismissed());
      await tester.pumpAndSettle();
      expect(find.textContaining('could not be saved'), findsNothing);
    },
    variant: ios,
  );

  for (final save in [true, false]) {
    testWidgets(
      'removing a watermark updates details and composer with saving $save',
      (tester) async {
        final store = await launch(tester);
        final bloc = await completeRender(tester, save: save);
        expect(bloc.state.result?.watermarked, isTrue);
        await tester.ensureVisible(find.text('Details'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Details'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Start Pro'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(SubscriptionRepository(store).current.isPro, isTrue);
        expect(find.text('Remove'), findsNothing);
        expect(bloc.state.result?.watermarked, isFalse);
        final saved = HistoryRepository(store).items;
        if (save) {
          expect(saved.single.watermarked, isFalse);
        } else {
          expect(saved, isEmpty);
        }
      },
      variant: ios,
    );
  }

  testWidgets(
    'discarding an unsaved result clears it without creating history',
    (tester) async {
      final store = await launch(tester);
      final bloc = await completeRender(tester, save: false);
      await tester.ensureVisible(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(bloc.state.result, isNull);
      expect(HistoryRepository(store).items, isEmpty);
    },
    variant: ios,
  );

  testWidgets('dismissing the quota offer keeps the last image accessible', (
    tester,
  ) async {
    await launch(tester);
    final usage = tester
        .element(find.byType(GeneratePage))
        .read<UsageRepository>();
    for (var i = 0; i < UsageRepository.freeDailyLimit - 1; i++) {
      await usage.recordGeneration();
    }
    final bloc = await completeRender(tester, save: false);
    final image = bloc.state.result;
    bloc.add(const GenerateRequested());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(bloc.state.status, GenerateStatus.success);
    expect(bloc.state.result, image);
    expect(usage.remainingToday(), 0);
  }, variant: ios);

  testWidgets('a new day refreshes the visible allowance on resume', (
    tester,
  ) async {
    final store = await launch(tester);
    final usage = tester
        .element(find.byType(GeneratePage))
        .read<UsageRepository>();
    await usage.recordGeneration();
    await tester.pumpAndSettle();
    expect(find.text('4 left today'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await store.writeObject('usage.v2', {'day': 20000101, 'count': 1});
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('5 left today'), findsOneWidget);
    await tester.tap(tab('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('0 of 5 today'), findsOneWidget);
  }, variant: ios);

  testWidgets('the library can reopen the image still on the canvas', (
    tester,
  ) async {
    await launch(tester);
    final bloc = await completeRender(tester, save: true);
    await tester.tap(tab('Library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A paper lantern'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(bloc.state.result, isNull);
  }, variant: ios);

  for (final (width, height, scale) in [
    (320, 640, 1.0),
    (375, 812, 1.4),
    (844, 390, 1.0),
  ]) {
    testWidgets(
      'navigation stays usable at ${width}x$height and text scale $scale',
      (tester) async {
        await launch(
          tester,
          size: Size(width.toDouble(), height.toDouble()),
          scale: scale,
        );
        expect(find.text('5 left today'), findsOneWidget);
        await tester.tap(tab('Library'));
        await tester.pumpAndSettle();
        await tester.tap(tab('Settings'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Upgrade to Prism Pro'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Upgrade to Prism Pro'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        await tester.tap(tab('Create'));
        await tester.pumpAndSettle();
        expect(find.byType(GeneratePage), findsOneWidget);
      },
      variant: ios,
    );
  }
}

class _PendingHistoryStore extends PreferencesStore {
  _PendingHistoryStore(super.prefs, this.write);

  final Completer<void> write;

  @override
  Future<void> writeList(String key, List<Map<String, dynamic>> value) async {
    await write.future;
    await super.writeList(key, value);
  }
}
