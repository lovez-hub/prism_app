import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/data/local/preferences_store.dart';
import 'package:test_app/data/models/subscription.dart';
import 'package:test_app/data/repositories/subscription_repository.dart';
import 'package:test_app/features/paywall/paywall_cubit.dart';

void main() {
  late SubscriptionRepository repository;
  late PaywallCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository = SubscriptionRepository(await PreferencesStore.open());
    cubit = PaywallCubit(repository);
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
    await repository.dispose();
  });

  testWidgets('a purchase keeps the selected plan until completion', (
    tester,
  ) async {
    final pending = cubit.purchase();
    cubit.selectPlan(PlanId.monthly);
    await tester.pump(const Duration(milliseconds: 1500));
    await pending;
    expect(cubit.state.status, PurchaseStatus.succeeded);
    expect(cubit.state.selectedPlan, repository.current.plan);
  });

  for (final restore in [true, false]) {
    testWidgets('closing during ${restore ? "restore" : "purchase"} is safe', (
      tester,
    ) async {
      final pending = restore ? cubit.restore() : cubit.purchase();
      final done = expectLater(pending, completes);
      await cubit.close();
      await tester.pump(const Duration(milliseconds: 1500));
      await done;
    });
  }
}
