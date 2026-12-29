/// Labels given to accounts the user did not name. Labels stay required and
/// unique in storage and sync; the user never has to type one.
abstract final class AccountLabel {
  static const first = '默认账号';
  static const maxLength = 60;
  static final _numbered = RegExp(r'^账号 \d+$');

  /// The first free automatic label on a platform.
  static String next(Iterable<String> taken) {
    final used = taken.toSet();
    if (!used.contains(first)) return first;
    var n = 2;
    while (used.contains('账号 $n')) {
      n++;
    }
    return '账号 $n';
  }

  /// Whether nobody chose this label, so the signed-in account may replace it.
  static bool isAutomatic(String label) =>
      label == first || _numbered.hasMatch(label);

  /// The label for display, or null when it says nothing about the account.
  static String? shown(String label) => label == first ? null : label;

  /// The label [current] becomes once the platform reported [accountName]
  /// (an email or user name), or null to keep it.
  static String? fromPlatform(
    String current,
    String? accountName,
    Iterable<String> taken,
  ) {
    final name = accountName?.trim() ?? '';
    if (name.isEmpty || name.length > maxLength || name == current) return null;
    if (!isAutomatic(current) || taken.contains(name)) return null;
    return name;
  }
}
