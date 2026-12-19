import 'package:drift/drift.dart';

import '../../domain/entities/account.dart';
import '../../domain/entities/platform.dart';
import '../../domain/entities/read_channel.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_category.dart';
import '../../domain/value_objects/billing_cycle.dart';
import 'app_database.dart';
import 'custom_platform_style.dart';

/// Seed extended custom categories for both the editor and snapshot reader.
Future<Set<String>> initialSubscriptionFields(
  AppDatabase db,
  String platformId,
) async {
  final row =
      await (db.select(db.customPlatforms)
            ..where((p) => p.id.equals(platformId) & p.deletedAt.isNull()))
          .getSingleOrNull();
  return SubscriptionCategory.initialFields(row?.category);
}

/// Row → entity mapping for drift rows. Timestamps are stored in UTC.

extension AccountRowMapper on AccountRow {
  Account toEntity() => Account(
    id: id,
    userId: userId,
    platformId: platformId,
    label: label,
    note: note,
    sessionKey: sessionKey,
    lastReadAt: lastReadAt,
    readStatus: readStatus,
    localUpdatedAt: localUpdatedAt,
    serverUpdatedAt: serverUpdatedAt,
  );
}

extension SubscriptionRowMapper on SubscriptionRow {
  Subscription toEntity() => Subscription(
    id: id,
    userId: userId,
    accountId: accountId,
    planName: planName,
    priceMinor: priceMinor,
    currency: currency,
    cycle: BillingCycle(unit: cycleUnit, count: cycleCount),
    anchorDate: anchorDate,
    nextDueDate: nextDueDate,
    autoRenew: autoRenew,
    status: status,
    source: source,
    isBundled: isBundled,
    bundledWith: bundledWith,
    noExpiry: noExpiry,
    quotaUnit: quotaUnit,
    quotaUsed: quotaUsed,
    quotaTotal: quotaTotal,
    quotaCurrency: quotaCurrency,
    manualFields: manualFields,
    reminderOffsets: reminderOffsets,
    note: note,
    localUpdatedAt: localUpdatedAt,
    serverUpdatedAt: serverUpdatedAt,
    deletedAt: deletedAt,
  );
}

extension SubscriptionEntityMapper on Subscription {
  /// Companion for insert/replace; marks the row dirty for sync (§5).
  SubscriptionsCompanion toCompanion({bool dirty = true}) =>
      SubscriptionsCompanion(
        id: Value(id),
        userId: Value(userId),
        accountId: Value(accountId),
        planName: Value(planName),
        priceMinor: Value(priceMinor),
        currency: Value(currency),
        cycleUnit: Value(cycle.unit),
        cycleCount: Value(cycle.count),
        anchorDate: Value(anchorDate),
        nextDueDate: Value(nextDueDate),
        autoRenew: Value(autoRenew),
        status: Value(status),
        source: Value(source),
        isBundled: Value(isBundled),
        bundledWith: Value(bundledWith),
        noExpiry: Value(noExpiry),
        quotaUnit: Value(quotaUnit),
        quotaUsed: Value(quotaUsed),
        quotaTotal: Value(quotaTotal),
        quotaCurrency: Value(quotaCurrency),
        manualFields: Value(manualFields),
        reminderOffsets: Value(reminderOffsets),
        note: Value(note),
        localUpdatedAt: Value(localUpdatedAt.toUtc()),
        serverUpdatedAt: Value(serverUpdatedAt?.toUtc()),
        deletedAt: Value(deletedAt?.toUtc()),
        dirty: Value(dirty),
      );
}

extension CustomPlatformRowMapper on CustomPlatformRow {
  Platform toEntity() {
    final (light, dark) = customPlatformColors(name);
    return Platform(
      id: id,
      name: name,
      monogram: monogram ?? customPlatformMonogram(name),
      colorLight: light,
      colorDark: dark,
      iconEmoji: iconEmoji,
      localIconPath: localIconPath,
      homepageUrl: homepageUrl,
      category: category,
      readChannel: readChannel,
      supportsWebReader: readsFromPanel(readChannel, homepageUrl),
      isCustom: true,
    );
  }
}
