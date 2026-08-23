import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/subscription.dart';
import '../../data/repositories/subscription_repository.dart';
import '../../data/repositories/usage_repository.dart';

/// "What is this user allowed to do right now" — subscription state and the
/// free tier's daily budget in one place, because every screen that cares
/// about one cares about the other.
class Entitlements extends Equatable {
  const Entitlements({required this.subscription, required this.usedToday});

  final Subscription subscription;
  final int usedToday;

  bool get isPro => subscription.isPro;

  int get dailyLimit => UsageRepository.freeDailyLimit;

  int get remainingToday =>
      isPro ? -1 : (dailyLimit - usedToday).clamp(0, dailyLimit);

  bool get canGenerate => isPro || remainingToday > 0;

  @override
  List<Object?> get props => [subscription, usedToday];
}

class EntitlementsCubit extends Cubit<Entitlements> {
  EntitlementsCubit({
    required SubscriptionRepository subscriptions,
    required UsageRepository usage,
  }) : _subscriptions = subscriptions,
       _usage = usage,
       super(
         Entitlements(
           subscription: subscriptions.current,
           usedToday: usage.usedToday(),
         ),
       ) {
    _subscriptionSub = _subscriptions.watch().listen(
      (value) => emit(
        Entitlements(subscription: value, usedToday: state.usedToday),
      ),
    );
    _usageSub = _usage.watchUsedToday().listen(
      (value) => emit(
        Entitlements(subscription: state.subscription, usedToday: value),
      ),
    );
  }

  final SubscriptionRepository _subscriptions;
  final UsageRepository _usage;
  late final StreamSubscription<Subscription> _subscriptionSub;
  late final StreamSubscription<int> _usageSub;

  /// Demo affordance — see the Settings screen.
  Future<void> cancelSubscription() => _subscriptions.cancel();

  Future<bool> restorePurchases() => _subscriptions.restore();

  @override
  Future<void> close() async {
    await _subscriptionSub.cancel();
    await _usageSub.cancel();
    return super.close();
  }
}
