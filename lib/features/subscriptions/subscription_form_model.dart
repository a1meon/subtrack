import '../../domain/entities/plan_preset.dart';
import '../../domain/entities/platform_category.dart';
import '../../domain/entities/quota_unit.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/entities/subscription_category.dart';
import '../../domain/entities/subscription_draft.dart';
import '../../domain/entities/subscription_status.dart';
import '../../domain/services/due_date.dart';
import '../../domain/value_objects/alert_level.dart';
import '../../domain/value_objects/billing_cycle.dart';
import '../../domain/value_objects/cycle_unit.dart';
import '../../domain/value_objects/local_date.dart';
import '../../shared/format.dart';
import '../../shared/quota_format.dart';

// Pure state of the add/edit form (docs/design/04 §3): no Flutter, so the
// due-date preview, validation and draft building are unit-tested.

/// Cycle segments: 每周 / 每月 / 每季 / 每年 / 自定义.
enum CyclePreset { week, month, quarter, year, custom }

/// "我知道开始日期" / "我知道到期日" (default).
enum DateMode { start, due }

/// Form fields that can carry a validation error.
enum FormFieldId {
  accountLabel,
  price,
  customCount,
  bundledWith,
  quotaUsed,
  quotaTotal,
  draft,
}

/// Mutable form state; the editor widget owns one and calls setState.
class SubscriptionFormModel {
  SubscriptionFormModel({required LocalDate today, this.currency = 'USD'})
    : startDate = today,
      dueDate = today.addDays(30),
      quotaCurrency = currency;

  /// Prefills from an existing subscription (edit mode).
  factory SubscriptionFormModel.fromSubscription(
    Subscription s, {
    required LocalDate today,
  }) {
    final price = s.price;
    final baseCurrency = price?.currency ?? 'USD';
    final quotaCur = s.quotaCurrency ?? baseCurrency;
    final m = SubscriptionFormModel(today: today, currency: baseCurrency)
      ..original = s
      ..categoryOverride = SubscriptionCategory.read(s.manualFields)
      ..accountId = s.accountId
      ..planName = s.planName
      ..priceText = price == null
          ? ''
          : minorToInput(price.priceMinor, price.currency)
      ..startDate = s.anchorDate
      ..dueDate = s.nextDueDate
      ..dateMode = DateMode.due
      ..autoRenew = s.autoRenew
      ..noExpiry = s.noExpiry
      ..isBundled = s.isBundled
      ..bundledWith = s.bundledWith ?? ''
      ..quotaUnit = s.quotaUnit
      ..quotaCurrency = quotaCur
      ..quotaUsedText = _formatQuotaForInput(s.quotaUsed, s.quotaUnit, quotaCur)
      ..quotaTotalText = _formatQuotaForInput(
        s.quotaTotal,
        s.quotaUnit,
        quotaCur,
      )
      ..paused = s.status == SubscriptionStatus.paused
      ..useGlobalReminders = s.reminderOffsets == null
      ..offsets = {...?s.reminderOffsets}
      ..note = s.note ?? '';
    m._applyCycle(s.cycle);
    return m;
  }

  /// The subscription being edited; null when adding.
  Subscription? original;

  /// Null follows the platform's primary category.
  PlatformCategory? categoryOverride;

  String? accountId;

  /// Creating a new account; [newAccountLabel] is then required.
  bool newAccount = false;
  String newAccountLabel = '';

  String planName = '';
  String priceText = '';
  String currency;
  CyclePreset preset = CyclePreset.month;
  int customCount = 1;

  /// Custom cycles: every N days or N months (also weeks/years when an
  /// existing subscription uses them).
  CycleUnit customUnit = CycleUnit.month;
  DateMode dateMode = DateMode.due;
  LocalDate startDate;
  LocalDate dueDate;
  bool autoRenew = true;

  /// V2: no fixed expiration date (e.g. one-time traffic pack or prepaid API).
  bool noExpiry = false;

  /// V2: bundled / 0-cost included benefit (e.g. via 88VIP).
  bool isBundled = false;
  String bundledWith = '';

  /// V2: optional manual quota / traffic / balance tracking.
  QuotaUnit? quotaUnit;
  String quotaUsedText = '';
  String quotaTotalText = '';
  String quotaCurrency;

  bool paused = false;
  bool useGlobalReminders = true;

  /// Per-subscription offsets when [useGlobalReminders] is off.
  Set<int> offsets = {3, 1};
  String note = '';

  bool get isEdit => original != null;

  BillingCycle get cycle => switch (preset) {
    CyclePreset.week => const BillingCycle(unit: CycleUnit.week),
    CyclePreset.month => BillingCycle.monthly,
    CyclePreset.quarter => BillingCycle.quarterly,
    CyclePreset.year => BillingCycle.yearly,
    CyclePreset.custom => BillingCycle(
      unit: customUnit,
      count: customCount.clamp(1, 120),
    ),
  };

  void _applyCycle(BillingCycle c) {
    if (c.count == 1 && c.unit == CycleUnit.week) {
      preset = CyclePreset.week;
    } else if (c.count == 1 && c.unit == CycleUnit.month) {
      preset = CyclePreset.month;
    } else if (c.count == 3 && c.unit == CycleUnit.month) {
      preset = CyclePreset.quarter;
    } else if (c.count == 1 && c.unit == CycleUnit.year) {
      preset = CyclePreset.year;
    } else {
      preset = CyclePreset.custom;
      customCount = c.count;
      customUnit = c.unit;
    }
  }

  /// Switches the last preset turned on; the next preset turns them off again.
  bool _bundledByPreset = false;
  bool _noExpiryByPreset = false;

  /// Applies an L3 [PlanPreset] chip in one tap. A 0-cost preset is a bundled
  /// benefit; an unpriced traffic pack or prepaid balance has no expiry.
  void applyPlanPreset(PlanPreset p) {
    if (_bundledByPreset) {
      isBundled = false;
      bundledWith = '';
      _bundledByPreset = false;
    }
    if (_noExpiryByPreset) {
      noExpiry = false;
      autoRenew = true;
      _noExpiryByPreset = false;
    }
    planName = p.planName;
    final minor = p.priceMinor;
    final cur = p.currency;
    if (minor != null && cur != null) {
      currency = cur;
      priceText = minorToInput(minor, cur);
      if (minor == 0 && !isBundled) {
        isBundled = true;
        _bundledByPreset = true;
      }
    } else {
      priceText = '';
      if (!noExpiry && RegExp('不限时|余额').hasMatch(p.planName)) {
        noExpiry = true;
        autoRenew = false;
        _noExpiryByPreset = true;
      }
    }
    _applyCycle(p.cycle);
  }

  int? get priceMinor => parseAmountToMinor(priceText, currency);

  /// Price minor sent to [SubscriptionDraft]; defaults to `0` when [isBundled]
  /// or [noExpiry] and the user left the price blank.
  int? get effectivePriceMinor {
    if (priceText.trim().isEmpty && (isBundled || noExpiry)) return 0;
    return priceMinor;
  }

  int? get parsedQuotaUsed =>
      _parseQuotaInput(quotaUsedText, quotaUnit, quotaCurrency);

  int? get parsedQuotaTotal =>
      _parseQuotaInput(quotaTotalText, quotaUnit, quotaCurrency);

  /// Required fields filled in: enables「保存」.
  bool get canSave =>
      (priceText.trim().isNotEmpty || isBundled || noExpiry) &&
      (accountId != null || newAccount) &&
      (!newAccount || newAccountLabel.trim().isNotEmpty);

  /// Anchor for due-date stepping: the start date, or the due date itself
  /// (keeping the original anchor while the due date is unchanged, so
  /// month-end clamping survives edits).
  LocalDate get anchor {
    if (dateMode == DateMode.start) return startDate;
    final o = original;
    if (o != null && o.nextDueDate == dueDate && o.cycle == cycle) {
      return o.anchorDate;
    }
    return dueDate;
  }

  /// Computes the preview block shown under the date fields.
  DuePreview preview(LocalDate today) {
    final c = cycle;
    final LocalDate next;
    LocalDate? suggested;
    if (dateMode == DateMode.start) {
      next = nextDue(startDate, c, today);
    } else {
      next = dueDate;
      if (dueDate.isBefore(today) && autoRenew) {
        suggested = nextDue(dueDate, c, today);
      }
    }
    final a = anchor;
    final after1 = advanceOnePeriod(a, c, next);
    final after2 = advanceOnePeriod(a, c, after1);
    final days = today.daysUntil(next);
    return DuePreview(
      next: next,
      daysLeft: days,
      following: [after1, after2],
      level: paused ? AlertLevel.muted : levelForDays(days),
      suggested: suggested,
    );
  }

  /// Applies the suggested date of a past due date.
  void useSuggested(LocalDate today) {
    final s = preview(today).suggested;
    if (s != null) dueDate = s;
  }

  /// Field errors; empty map = valid. [siblingLabels] are the labels of
  /// existing accounts on the platform (for uniqueness).
  Map<FormFieldId, String> validate({
    Iterable<String> siblingLabels = const [],
  }) {
    final errors = <FormFieldId, String>{};
    if (newAccount) {
      final label = newAccountLabel.trim();
      if (label.isEmpty) {
        errors[FormFieldId.accountLabel] = '请填写账号备注';
      } else if (label.runes.length > 60) {
        errors[FormFieldId.accountLabel] = '账号备注最多 60 个字';
      } else if (siblingLabels.contains(label)) {
        errors[FormFieldId.accountLabel] = '这个平台已有同名账号，请换一个备注';
      }
    }
    if (priceText.trim().isEmpty) {
      if (!isBundled && !noExpiry) {
        errors[FormFieldId.price] = '请填写价格';
      }
    } else if (priceMinor == null) {
      errors[FormFieldId.price] = currencyDecimals(currency) == 0
          ? '请输入整数金额'
          : '请输入有效金额，最多两位小数';
    }
    if (preset == CyclePreset.custom &&
        (customCount < 1 || customCount > 120)) {
      errors[FormFieldId.customCount] = '周期需在 1–120 之间';
    }
    if (isBundled && bundledWith.trim().runes.length > 100) {
      errors[FormFieldId.bundledWith] = '归属权益包最多 100 个字';
    }
    final unit = quotaUnit;
    if (unit != null) {
      if (unit != QuotaUnit.balanceMinor &&
          quotaUsedText.trim().isNotEmpty &&
          parsedQuotaUsed == null) {
        errors[FormFieldId.quotaUsed] = '请输入有效的非负数值';
      }
      if (quotaTotalText.trim().isNotEmpty && parsedQuotaTotal == null) {
        errors[FormFieldId.quotaTotal] = unit == QuotaUnit.balanceMinor
            ? '请输入有效余额'
            : '请输入有效的非负数值';
      }
    }
    return errors;
  }

  /// Builds the draft for `SubscriptionRepository.upsert`. Call only when
  /// [validate] is empty. [editedFields] lists what the user changed
  /// (everything entered, for a new subscription).
  SubscriptionDraft toDraft({
    required String accountId,
    required LocalDate today,
  }) {
    final next = preview(today).next;
    final o = original;
    final price = effectivePriceMinor!;
    final reminder = useGlobalReminders
        ? null
        : (offsets.toList()..sort((a, b) => b - a));
    final effectiveAutoRenew = noExpiry ? false : autoRenew;
    final used = quotaUnit == QuotaUnit.balanceMinor ? null : parsedQuotaUsed;
    final total = parsedQuotaTotal;
    final effectiveQuotaUnit =
        (quotaUnit != null && (used != null || total != null))
        ? quotaUnit
        : null;
    final effectiveQuotaCurrency = effectiveQuotaUnit == QuotaUnit.balanceMinor
        ? quotaCurrency
        : null;
    final effectiveBundledWith = isBundled && bundledWith.trim().isNotEmpty
        ? bundledWith.trim()
        : null;

    final edited = <String>{
      if (categoryOverride != null &&
          (o == null ||
              categoryOverride != SubscriptionCategory.read(o.manualFields)))
        SubscriptionCategory.tag(categoryOverride!),
      if (o == null || o.planName != planName.trim()) 'planName',
      if (o == null || o.priceMinor != price) 'priceMinor',
      if (o == null || o.currency != currency) 'currency',
      if (o == null || o.cycle != cycle) 'cycle',
      if (o == null || o.nextDueDate != next) 'nextDueDate',
      if (o == null || o.autoRenew != effectiveAutoRenew) 'autoRenew',
    };
    return SubscriptionDraft(
      id: o?.id,
      accountId: accountId,
      planName: planName.trim(),
      priceMinor: price,
      currency: currency,
      cycle: cycle,
      anchorDate: anchor,
      nextDueDate: next,
      autoRenew: effectiveAutoRenew,
      noExpiry: noExpiry,
      isBundled: isBundled,
      bundledWith: effectiveBundledWith,
      quotaUnit: effectiveQuotaUnit,
      quotaUsed: effectiveQuotaUnit == null ? null : used,
      quotaTotal: effectiveQuotaUnit == null ? null : total,
      quotaCurrency: effectiveQuotaCurrency,
      status: paused
          ? SubscriptionStatus.paused
          : (o != null && o.status != SubscriptionStatus.paused
                ? o.status
                : SubscriptionStatus.active),
      reminderOffsets: reminder,
      note: note.trim().isEmpty ? null : note.trim(),
      editedFields: edited,
    );
  }
}

String _formatQuotaForInput(int? raw, QuotaUnit? unit, String currency) {
  if (raw == null || unit == null) return '';
  switch (unit) {
    case QuotaUnit.bytes:
      final gb = raw / bytesPerGb;
      final fixed = gb.toStringAsFixed(2);
      return fixed
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');
    case QuotaUnit.balanceMinor:
      return minorToInput(raw, currency);
    case QuotaUnit.credits:
      return '$raw';
  }
}

int? _parseQuotaInput(String text, QuotaUnit? unit, String currency) {
  final trimmed = text.trim();
  if (trimmed.isEmpty || unit == null) return null;
  switch (unit) {
    case QuotaUnit.bytes:
      final cleaned = trimmed.replaceAll(',', '');
      final gb = double.tryParse(cleaned);
      if (gb == null || gb.isNaN || gb.isInfinite || gb < 0) return null;
      return (gb * bytesPerGb).round();
    case QuotaUnit.balanceMinor:
      return parseAmountToMinor(trimmed, currency);
    case QuotaUnit.credits:
      final cleaned = trimmed.replaceAll(',', '');
      final v = int.tryParse(cleaned);
      if (v == null || v < 0) return null;
      return v;
  }
}

/// Alert level for a day count with the default thresholds (§16.1), for
/// the preview before the subscription exists.
AlertLevel levelForDays(int days, {int danger = 3, int warning = 7}) {
  if (days <= danger) return AlertLevel.danger;
  if (days <= warning) return AlertLevel.warning;
  return AlertLevel.ok;
}

/// Result of [SubscriptionFormModel.preview].
class DuePreview {
  const DuePreview({
    required this.next,
    required this.daysLeft,
    required this.following,
    required this.level,
    this.suggested,
  });

  final LocalDate next;
  final int daysLeft;

  /// The two due dates after [next].
  final List<LocalDate> following;
  final AlertLevel level;

  /// Set when a past due date with auto-renew should roll forward.
  final LocalDate? suggested;
}
