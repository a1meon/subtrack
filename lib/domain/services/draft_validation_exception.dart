/// Thrown by `SubscriptionRepository.upsert` when `validateDraft` reports
/// problems. [problems] are user-facing messages.
class DraftValidationException implements Exception {
  const DraftValidationException(this.problems);

  final List<String> problems;

  @override
  String toString() => 'DraftValidationException: ${problems.join('; ')}';
}
