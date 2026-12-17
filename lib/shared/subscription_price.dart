// Everything in the UI that depends on whether a subscription's price is
// known lives here, so the nullable price (§3.1, §16.10) is handled in one
// place.
import '../domain/entities/subscription.dart';
import '../domain/entities/subscription_draft.dart';
import '../domain/entities/subscription_view.dart';
import '../domain/value_objects/money.dart';
import 'format.dart';

/// Copy shown wherever the price is unknown.
const unknownPriceLabel = '价格未知';

/// `$20.00`, or「价格未知」.
String priceLabel(Subscription s) {
  final price = s.price;
  return price == null ? unknownPriceLabel : formatMoney(price);
}

/// Screen-reader price: "20.00 美元" or「价格未知」.
String spokenPrice(Subscription s) {
  final price = s.price;
  return price == null ? unknownPriceLabel : spokenMoney(price);
}

/// Monthly cost as [Money]; null when the price is unknown.
Money? monthlyCost(SubscriptionView view) {
  final minor = view.monthlyCostMinor;
  final currency = view.subscription.currency;
  if (minor == null || currency == null) return null;
  return Money(priceMinor: minor, currency: currency);
}

/// Draft for re-saving [s] with changes, e.g. "续费一期".
///
/// Returns null when the price is unknown: `SubscriptionDraft` requires a
/// price (§13), so such subscriptions must be edited in the form first.
SubscriptionDraft? draftFromSubscription(Subscription s) {
  final price = s.price;
  if (price == null) return null;
  return SubscriptionDraft(
    id: s.id,
    accountId: s.accountId,
    planName: s.planName,
    priceMinor: price.priceMinor,
    currency: price.currency,
    cycle: s.cycle,
    anchorDate: s.anchorDate,
    nextDueDate: s.nextDueDate,
    autoRenew: s.autoRenew,
    status: s.status,
    reminderOffsets: s.reminderOffsets,
    note: s.note,
  );
}
