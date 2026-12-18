import '../entities/quota_unit.dart';
import '../entities/subscription.dart';
import '../entities/subscription_draft.dart';

/// Upper bound for `BillingCycle.count` (SQL `cycle_count between 1 and 120`).
const int maxCycleCount = 120;

/// Upper bound for one reminder offset in days.
const int maxReminderOffsetDays = 365;

/// Upper bound for the subscription note (SQL `char_length(note) <= 1000`).
const int maxSubscriptionNoteLength = 1000;

/// Upper bound for `bundledWith` (SQL `char_length(bundled_with) <= 100`).
const int maxBundledWithLength = Subscription.maxBundledWithLength;

final RegExp _iso4217 = RegExp(r'^[A-Z]{3}$');

/// Validates a [SubscriptionDraft] before it is saved (§13: "draft 校验在
/// domain"). Returns user-facing problems (Chinese); empty means valid.
List<String> validateDraft(SubscriptionDraft draft) {
  final problems = <String>[];
  if (draft.accountId.trim().isEmpty) {
    problems.add('请选择账号');
  }
  if (draft.priceMinor < 0) {
    problems.add('价格不能为负数');
  }
  if (!_iso4217.hasMatch(draft.currency)) {
    problems.add('币种需为 3 位大写 ISO 4217 代码，如 CNY、USD');
  }
  if (draft.cycle.count < 1 || draft.cycle.count > maxCycleCount) {
    problems.add('周期数需在 1–$maxCycleCount 之间');
  }
  final offsets = draft.reminderOffsets;
  if (offsets != null) {
    if (offsets.any((d) => d < 0 || d > maxReminderOffsetDays)) {
      problems.add('提醒天数需在 0–$maxReminderOffsetDays 之间');
    }
    if (offsets.toSet().length != offsets.length) {
      problems.add('提醒天数不能重复');
    }
  }
  final bundledWith = draft.bundledWith;
  if (bundledWith != null && bundledWith.runes.length > maxBundledWithLength) {
    problems.add('归属权益包名称最多 $maxBundledWithLength 字');
  }
  if (draft.quotaUsed != null && draft.quotaUsed! < 0) {
    problems.add('已用额度不能为负数');
  }
  if (draft.quotaTotal != null && draft.quotaTotal! < 0) {
    problems.add('总额度不能为负数');
  }
  if (draft.quotaUnit == null) {
    if (draft.quotaUsed != null || draft.quotaTotal != null) {
      problems.add('填写用量数值时必须指定额度单位');
    }
    if (draft.quotaCurrency != null) {
      problems.add('非余额类型不能设置额度币种');
    }
  } else if (draft.quotaUnit == QuotaUnit.balanceMinor) {
    final qc = draft.quotaCurrency;
    if (qc == null || !_iso4217.hasMatch(qc)) {
      problems.add('余额类型需填写 3 位大写 ISO 4217 额度币种');
    }
  } else if (draft.quotaCurrency != null) {
    problems.add('仅余额类型可设置额度币种');
  }
  final note = draft.note;
  if (note != null && note.runes.length > maxSubscriptionNoteLength) {
    problems.add('备注最多 $maxSubscriptionNoteLength 字');
  }
  return problems;
}
