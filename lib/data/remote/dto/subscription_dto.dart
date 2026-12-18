import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../domain/entities/data_source.dart';
import '../../../domain/entities/quota_unit.dart';
import '../../../domain/entities/subscription.dart';
import '../../../domain/entities/subscription_status.dart';
import '../../../domain/value_objects/cycle_unit.dart';
import '../../../domain/value_objects/local_date.dart';
import '../../local/app_database.dart';

/// Whitelist DTO for `public.subscriptions` (docs/architecture.md §4, §5,
/// `0002` V2 migration).
///
/// Converted directly from/to Drift [SubscriptionRow]. Per-subscription
/// `reminder_offsets` syncs (Scheme A); device-level settings, L1 secrets,
/// and local-only bookkeeping columns (`local_updated_at`, `dirty`,
/// `synced_at`) are never serialized.
@immutable
class SubscriptionDto {
  const SubscriptionDto({
    required this.id,
    required this.userId,
    required this.accountId,
    required this.planName,
    required this.priceMinor,
    required this.currency,
    required this.cycleUnit,
    required this.cycleCount,
    required this.anchorDate,
    required this.nextDueDate,
    required this.autoRenew,
    required this.status,
    required this.source,
    this.isBundled = false,
    this.bundledWith,
    this.noExpiry = false,
    this.quotaUnit,
    this.quotaUsed,
    this.quotaTotal,
    this.quotaCurrency,
    required this.manualFields,
    required this.reminderOffsets,
    this.note,
    this.serverUpdatedAt,
    this.deletedAt,
  });

  factory SubscriptionDto.fromRow(
    SubscriptionRow row, {
    required String userId,
  }) {
    final effectiveUserId = row.userId ?? userId;
    if (effectiveUserId.isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'must not be empty');
    }
    return SubscriptionDto(
      id: row.id,
      userId: effectiveUserId,
      accountId: row.accountId,
      planName: row.planName,
      priceMinor: row.priceMinor,
      currency: row.currency,
      cycleUnit: row.cycleUnit,
      cycleCount: row.cycleCount,
      anchorDate: row.anchorDate,
      nextDueDate: row.nextDueDate,
      autoRenew: row.autoRenew,
      status: row.status,
      source: row.source,
      isBundled: row.isBundled,
      bundledWith: row.bundledWith,
      noExpiry: row.noExpiry,
      quotaUnit: row.quotaUnit,
      quotaUsed: row.quotaUsed,
      quotaTotal: row.quotaTotal,
      quotaCurrency: row.quotaCurrency,
      manualFields: Set<String>.unmodifiable(row.manualFields),
      reminderOffsets: row.reminderOffsets == null
          ? null
          : List<int>.unmodifiable(row.reminderOffsets!),
      note: row.note,
      serverUpdatedAt: row.serverUpdatedAt?.toUtc(),
      deletedAt: row.deletedAt?.toUtc(),
    );
  }

  factory SubscriptionDto.fromRemoteJson(Map<String, Object?> json) {
    final priceMinor = (json['price_minor'] as num?)?.toInt();
    final currency = json['currency'] as String?;
    if ((priceMinor == null) != (currency == null)) {
      throw const FormatException(
        'price_minor and currency must both be null or both be set',
      );
    }

    final bundledWith = json['bundled_with'] as String?;
    if (!Subscription.hasValidBundledWith(bundledWith)) {
      throw const FormatException('bundled_with exceeds 100 characters');
    }

    final rawQuotaUnit = json['quota_unit'] as String?;
    final quotaUnit = rawQuotaUnit == null
        ? null
        : QuotaUnit.fromWire(rawQuotaUnit);
    final quotaUsed = (json['quota_used'] as num?)?.toInt();
    final quotaTotal = (json['quota_total'] as num?)?.toInt();
    final quotaCurrency = json['quota_currency'] as String?;
    if (!Subscription.hasValidQuota(
      quotaUnit,
      quotaUsed,
      quotaTotal,
      quotaCurrency,
    )) {
      throw const FormatException(
        'invalid quota 4-tuple (quota_unit, quota_used, quota_total, quota_currency)',
      );
    }

    final rawManual = json['manual_fields'] as List<Object?>? ?? const [];
    final rawOffsets = json['reminder_offsets'] as List<Object?>?;
    return SubscriptionDto(
      id: json['id']! as String,
      userId: json['user_id']! as String,
      accountId: json['account_id']! as String,
      planName: json['plan_name'] as String? ?? '',
      priceMinor: priceMinor,
      currency: currency,
      cycleUnit: CycleUnit.values.byName(json['cycle_unit']! as String),
      cycleCount: (json['cycle_count']! as num).toInt(),
      anchorDate: LocalDate.parse(json['anchor_date']! as String),
      nextDueDate: LocalDate.parse(json['next_due_date']! as String),
      autoRenew: json['auto_renew']! as bool,
      status: SubscriptionStatus.values.byName(json['status']! as String),
      source: DataSource.values.byName(json['source']! as String),
      isBundled: json['is_bundled'] as bool? ?? false,
      bundledWith: bundledWith,
      noExpiry: json['no_expiry'] as bool? ?? false,
      quotaUnit: quotaUnit,
      quotaUsed: quotaUsed,
      quotaTotal: quotaTotal,
      quotaCurrency: quotaCurrency,
      manualFields: Set<String>.unmodifiable([
        for (final f in rawManual) f! as String,
      ]),
      reminderOffsets: rawOffsets == null
          ? null
          : List<int>.unmodifiable([
              for (final o in rawOffsets) (o! as num).toInt(),
            ]),
      note: json['note'] as String?,
      serverUpdatedAt: DateTime.parse(json['updated_at']! as String).toUtc(),
      deletedAt: json['deleted_at'] == null
          ? null
          : DateTime.parse(json['deleted_at']! as String).toUtc(),
    );
  }

  final String id;
  final String userId;
  final String accountId;
  final String planName;
  final int? priceMinor;
  final String? currency;
  final CycleUnit cycleUnit;
  final int cycleCount;
  final LocalDate anchorDate;
  final LocalDate nextDueDate;
  final bool autoRenew;
  final SubscriptionStatus status;
  final DataSource source;
  final bool isBundled;
  final String? bundledWith;
  final bool noExpiry;
  final QuotaUnit? quotaUnit;
  final int? quotaUsed;
  final int? quotaTotal;
  final String? quotaCurrency;
  final Set<String> manualFields;
  final List<int>? reminderOffsets;
  final String? note;

  /// Server-authoritative `updated_at`; null until returned by Supabase.
  final DateTime? serverUpdatedAt;
  final DateTime? deletedAt;

  /// Explicit whitelist payload for `public.subscriptions` upsert.
  ///
  /// Never includes `local_updated_at`, `server_updated_at`, `dirty`,
  /// `synced_at`, `created_at`, `updated_at`, or any secret/local fields.
  Map<String, Object?> toRemoteJson() {
    final sortedManual = manualFields.toList()..sort();
    return {
      'id': id,
      'user_id': userId,
      'account_id': accountId,
      'plan_name': planName,
      'price_minor': priceMinor,
      'currency': currency,
      'cycle_unit': cycleUnit.name,
      'cycle_count': cycleCount,
      'anchor_date': anchorDate.toString(),
      'next_due_date': nextDueDate.toString(),
      'auto_renew': autoRenew,
      'status': status.name,
      'source': source.name,
      'is_bundled': isBundled,
      'bundled_with': bundledWith,
      'no_expiry': noExpiry,
      'quota_unit': quotaUnit?.wireValue,
      'quota_used': quotaUsed,
      'quota_total': quotaTotal,
      'quota_currency': quotaCurrency,
      'manual_fields': sortedManual,
      'reminder_offsets': reminderOffsets == null
          ? null
          : List<int>.of(reminderOffsets!),
      'note': note,
      'deleted_at': deletedAt?.toUtc().toIso8601String(),
    };
  }

  /// Maps a server-confirmed DTO to a clean local Drift companion.
  SubscriptionsCompanion toLocalCompanion({required DateTime syncedAt}) {
    final serverTime = serverUpdatedAt?.toUtc();
    if (serverTime == null) {
      throw StateError('serverUpdatedAt is required to write a synced row');
    }
    return SubscriptionsCompanion(
      id: Value(id),
      userId: Value(userId),
      accountId: Value(accountId),
      planName: Value(planName),
      priceMinor: Value(priceMinor),
      currency: Value(currency),
      cycleUnit: Value(cycleUnit),
      cycleCount: Value(cycleCount),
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
      localUpdatedAt: Value(serverTime),
      serverUpdatedAt: Value(serverTime),
      deletedAt: Value(deletedAt?.toUtc()),
      dirty: const Value(false),
      syncedAt: Value(syncedAt.toUtc()),
    );
  }

  SubscriptionDto copyWith({DateTime? serverUpdatedAt}) => SubscriptionDto(
    id: id,
    userId: userId,
    accountId: accountId,
    planName: planName,
    priceMinor: priceMinor,
    currency: currency,
    cycleUnit: cycleUnit,
    cycleCount: cycleCount,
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
    serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
    deletedAt: deletedAt,
  );
}
