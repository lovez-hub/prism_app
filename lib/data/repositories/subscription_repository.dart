import 'dart:async';

import '../local/preferences_store.dart';
import '../models/subscription.dart';

/// Fake billing. A real implementation would sit behind this same interface
/// (StoreKit / RevenueCat), which is why the purchase call is async and can
/// in principle fail.
class SubscriptionRepository {
  SubscriptionRepository(this._store) {
    final json = _store.readObject(_key);
    _current = json == null
        ? const Subscription.free()
        : Subscription.fromJson(json);
  }

  final PreferencesStore _store;
  static const _key = 'subscription.v1';

  late Subscription _current;
  final _controller = StreamController<Subscription>.broadcast();

  Subscription get current => _current;

  Stream<Subscription> watch() async* {
    yield _current;
    yield* _controller.stream;
  }

  Future<void> purchase(PlanId plan, {required DateTime now}) async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    await _set(Subscription(plan: plan, purchasedAt: now));
  }

  /// Returns false when there was nothing to restore, which is the case the
  /// UI actually has to say something about.
  Future<bool> restore() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return _current.isPro;
  }

  Future<void> cancel() => _set(const Subscription.free());

  Future<void> _set(Subscription next) async {
    _current = next;
    _controller.add(next);
    await _store.writeObject(_key, next.toJson());
  }

  Future<void> dispose() => _controller.close();
}
