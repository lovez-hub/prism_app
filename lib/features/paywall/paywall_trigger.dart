/// Where the paywall was opened from. It changes the headline only — the
/// offer itself is always the same, so the user never feels bait-and-switched.
class PaywallTrigger {
  const PaywallTrigger._(this.title, this.subtitle);

  const PaywallTrigger.general()
    : title = 'Get more out of Prism',
      subtitle = 'Every style, every ratio, every day.';

  /// A locked option was tapped.
  factory PaywallTrigger.option(String label) => PaywallTrigger._(
    'Unlock $label',
    '$label is part of Prism Pro — along with everything below.',
  );

  /// The free daily allowance ran out mid-flow.
  const PaywallTrigger.quota()
    : title = "You've used today's free images",
      subtitle =
          'Free accounts get 5 images a day. Pro removes the limit entirely.';

  const PaywallTrigger.watermark()
    : title = 'Remove the watermark',
      subtitle = 'Pro images are exported clean, at full quality.';

  final String title;
  final String subtitle;
}
