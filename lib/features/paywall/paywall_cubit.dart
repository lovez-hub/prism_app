import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/subscription.dart';
import '../../data/repositories/subscription_repository.dart';

enum PurchaseStatus { idle, purchasing, restoring, succeeded, failed }

class PaywallState extends Equatable {
  const PaywallState({
    this.selectedPlan = PlanId.annual,
    this.status = PurchaseStatus.idle,
    this.message,
  });

  final PlanId selectedPlan;
  final PurchaseStatus status;
  final String? message;

  bool get isWorking =>
      status == PurchaseStatus.purchasing || status == PurchaseStatus.restoring;

  PaywallState copyWith({
    PlanId? selectedPlan,
    PurchaseStatus? status,
    String? message,
    bool clearMessage = false,
  }) => PaywallState(
    selectedPlan: selectedPlan ?? this.selectedPlan,
    status: status ?? this.status,
    message: clearMessage ? null : (message ?? this.message),
  );

  @override
  List<Object?> get props => [selectedPlan, status, message];
}

class PaywallCubit extends Cubit<PaywallState> {
  PaywallCubit(this._repository) : super(const PaywallState());

  final SubscriptionRepository _repository;

  void selectPlan(PlanId plan) => emit(state.copyWith(selectedPlan: plan));

  Future<void> purchase() async {
    if (state.isWorking) return;
    emit(
      state.copyWith(status: PurchaseStatus.purchasing, clearMessage: true),
    );
    try {
      await _repository.purchase(state.selectedPlan, now: DateTime.now());
      emit(state.copyWith(status: PurchaseStatus.succeeded));
    } on Exception {
      emit(
        state.copyWith(
          status: PurchaseStatus.failed,
          message: 'The purchase could not be completed. Nothing was charged.',
        ),
      );
    }
  }

  Future<void> restore() async {
    if (state.isWorking) return;
    emit(state.copyWith(status: PurchaseStatus.restoring, clearMessage: true));
    final restored = await _repository.restore();
    emit(
      restored
          ? state.copyWith(status: PurchaseStatus.succeeded)
          : state.copyWith(
              status: PurchaseStatus.idle,
              message: 'No previous purchase found on this device.',
            ),
    );
  }
}
