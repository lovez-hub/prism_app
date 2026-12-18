import 'package:equatable/equatable.dart';

enum PlanId {
  monthly('Monthly', r'$7.99', 'per month', null),
  annual('Annual', r'$49.99', 'per year', 'Save 48%');

  const PlanId(this.label, this.price, this.period, this.badge);

  final String label;
  final String price;
  final String period;
  final String? badge;
}

class Subscription extends Equatable {
  const Subscription({this.plan, this.purchasedAt});

  const Subscription.free() : plan = null, purchasedAt = null;

  final PlanId? plan;
  final DateTime? purchasedAt;

  bool get isPro => plan != null;

  DateTime? get renewsAt {
    final date = purchasedAt;
    if (date == null || plan == null) return null;
    final month = date.month + (plan == PlanId.annual ? 12 : 1);
    final lastDay = DateTime.utc(date.year, month + 1, 0).day;
    return date.copyWith(month: month, day: date.day.clamp(1, lastDay));
  }

  Map<String, dynamic> toJson() => {
    'plan': plan?.name,
    'purchasedAt': purchasedAt?.toIso8601String(),
  };

  static Subscription fromJson(Map<String, dynamic> json) {
    final planName = json['plan'];
    final timestamp = json['purchasedAt'];
    if (planName is! String || timestamp is! String) {
      return const Subscription.free();
    }
    final purchasedAt = DateTime.tryParse(timestamp);
    if (purchasedAt == null) return const Subscription.free();
    PlanId? plan;
    for (final value in PlanId.values) {
      if (value.name == planName) plan = value;
    }
    if (plan == null) return const Subscription.free();
    return Subscription(plan: plan, purchasedAt: purchasedAt);
  }

  @override
  List<Object?> get props => [plan, purchasedAt];
}
