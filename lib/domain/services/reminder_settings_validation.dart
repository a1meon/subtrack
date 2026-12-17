import '../entities/reminder_settings.dart';
import 'draft_validation.dart' show maxReminderOffsetDays;

/// Validates device reminder settings before they are saved. Returns
/// user-facing problems (Chinese); empty means valid. An empty offset list
/// is valid (no reminders unless a subscription sets its own offsets).
List<String> validateReminderSettings(ReminderSettings s) {
  final problems = <String>[];
  if (s.offsets.any((d) => d < 0 || d > maxReminderOffsetDays)) {
    problems.add('提醒天数需在 0–$maxReminderOffsetDays 之间');
  }
  if (s.offsets.toSet().length != s.offsets.length) {
    problems.add('提醒天数不能重复');
  }
  if (s.hour < 0 || s.hour > 23 || s.minute < 0 || s.minute > 59) {
    problems.add('提醒时间需在 00:00–23:59 之间');
  }
  return problems;
}

/// [s] with offsets sorted, farthest first (e.g. `[3, 1, 0]`), as stored.
ReminderSettings normalizeReminderSettings(ReminderSettings s) =>
    s.copyWith(offsets: [...s.offsets]..sort((a, b) => b.compareTo(a)));
