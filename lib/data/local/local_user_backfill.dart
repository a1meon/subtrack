import 'package:drift/drift.dart';

import 'app_database.dart';

/// First Supabase sign-in on this device: every row created while signed
/// out (`user_id IS NULL`) is assigned to [userId] and marked dirty, so the
/// next push uploads it (§3.1). Returns the number of rows updated.
Future<int> backfillLocalUserId(
  AppDatabase db,
  String userId,
) => db.transaction(() async {
  var n = 0;
  n += await (db.update(db.customPlatforms)..where((t) => t.userId.isNull()))
      .write(
        CustomPlatformsCompanion(
          userId: Value(userId),
          dirty: const Value(true),
        ),
      );
  n += await (db.update(db.accounts)..where((t) => t.userId.isNull())).write(
    AccountsCompanion(userId: Value(userId), dirty: const Value(true)),
  );
  n += await (db.update(db.subscriptions)..where((t) => t.userId.isNull()))
      .write(
        SubscriptionsCompanion(userId: Value(userId), dirty: const Value(true)),
      );
  return n;
});
