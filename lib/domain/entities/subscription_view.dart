import 'package:freezed_annotation/freezed_annotation.dart';

import '../value_objects/alert_level.dart';
import 'account.dart';
import 'platform.dart';
import 'platform_category.dart';
import 'subscription.dart';
import 'subscription_category.dart';

part 'subscription_view.freezed.dart';

/// Read model for lists and detail pages (§13): Subscription + platform +
/// account + daysLeft + alertLevel + monthlyCostMinor.
@freezed
abstract class SubscriptionView with _$SubscriptionView {
  const factory SubscriptionView({
    required Subscription subscription,
    required Platform platform,
    required Account account,

    /// Calendar days until `nextDueDate`; negative when overdue.
    required int daysLeft,
    required AlertLevel alertLevel,

    /// Monthly cost in `subscription.currency` minor units; null when the
    /// price is unknown.
    int? monthlyCostMinor,
  }) = _SubscriptionView;

  const SubscriptionView._();

  PlatformCategory get category =>
      SubscriptionCategory.read(subscription.manualFields) ?? platform.category;

  String get platformName => platform.name;
  String get accountLabel => account.label;
}
