/// Wraps a sensitive value (cookie, token, password) so it never leaks via
/// `toString()` into logs or crash reports (docs/architecture.md §12).
class Secret<T extends Object> {
  const Secret(this.value);

  /// Access deliberately; never log it.
  final T value;

  @override
  String toString() => '***';
}
