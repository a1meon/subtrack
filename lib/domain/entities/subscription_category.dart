import 'platform_category.dart';

/// V2 sync accepts free-form strings in manual_fields, but no subscription
/// category column. Reserve one tag per manually classified subscription.
/// Older clients keep unknown field names through read, edit and sync.
abstract final class SubscriptionCategory {
  static const _prefix = 'category:';

  static String tag(PlatformCategory category) =>
      '$_prefix${category.wireValue}';

  static PlatformCategory? read(Set<String> fields) {
    for (final category in PlatformCategory.values) {
      if (fields.contains(tag(category))) return category;
    }
    return null;
  }

  /// Only replace the previous choice if this edit actually sets a category.
  static Set<String> merge(Set<String> current, Set<String> edits) {
    final changing = read(edits) != null;
    return {
      for (final field in current)
        if (!changing || !field.startsWith(_prefix)) field,
      ...edits,
    };
  }

  /// Preserve a new custom platform's extended choice on its subscriptions
  /// because the V2 custom_platforms table receives "other".
  static Set<String> initialFields(PlatformCategory? customCategory) => {
    if (customCategory != null && !customCategory.supportsV2PlatformSync)
      tag(customCategory),
  };
}
