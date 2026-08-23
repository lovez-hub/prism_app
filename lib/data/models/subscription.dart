import 'package:equatable/equatable.dart';

enum PlanId {
  monthly('Monthly', r'$7.99', 'per month', null),
  annual('Annual', r'$49.99', 'per year', 'Save 48%');

  const PlanId(this.label, this.price, this.period, this.badge);

  final String label;
  final String price;
  final String period;
  final String? badge;

  /// Only used to render "renews on ..." on the settings screen.
  Duration get term =>
      this == PlanId.annual ? const Duration(days: 365) : const Duration(days: 30);
}

class Subscription extends Equatable {
  const Subscription({this.plan, this.purchasedAt});

  const Subscription.free() : plan = null, purchasedAt = null;

  final PlanId? plan;
  final DateTime? purchasedAt;

  bool get isPro => plan != null;

  DateTime? get renewsAt => purchasedAt?.add(plan?.term ?? Duration.zero);

  Map<String, dynamic> toJson() => {
    'plan': plan?.name,
    'purchasedAt': purchasedAt?.toIso8601String(),
  };

  static Subscription fromJson(Map<String, dynamic> json) {
    final planName = json['plan'] as String?;
    if (planName == null) return const Subscription.free();
    PlanId? plan;
    for (final value in PlanId.values) {
      if (value.name == planName) plan = value;
    }
    if (plan == null) return const Subscription.free();
    return Subscription(
      plan: plan,
      purchasedAt: DateTime.tryParse(json['purchasedAt'] as String? ?? ''),
    );
  }

  @override
  List<Object?> get props => [plan, purchasedAt];
}
