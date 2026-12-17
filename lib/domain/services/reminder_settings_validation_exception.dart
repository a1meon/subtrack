/// Thrown by `ReminderService.updateSettings` when
/// `validateReminderSettings` reports problems. [problems] are user-facing
/// messages; nothing is saved.
class ReminderSettingsValidationException implements Exception {
  const ReminderSettingsValidationException(this.problems);

  final List<String> problems;

  @override
  String toString() =>
      'ReminderSettingsValidationException: ${problems.join('; ')}';
}
