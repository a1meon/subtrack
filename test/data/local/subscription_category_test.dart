import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/app_database.dart';
import 'package:subtrack/data/local/drift_account_repository.dart';
import 'package:subtrack/data/local/drift_platform_repository.dart';
import 'package:subtrack/data/local/drift_subscription_repository.dart';
import 'package:subtrack/data/remote/dto/custom_platform_dto.dart';
import 'package:subtrack/data/remote/dto/subscription_dto.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/subscription_category.dart';
import 'package:subtrack/features/home/home_sections.dart';
import 'package:subtrack/features/subscriptions/subscription_form_model.dart';

import 'local_test_env.dart';

void main() {
  test('all platform categories round-trip locally, remote payload respects migration 0002', () async {
    final env = LocalTestEnv();
    addTearDown(env.dispose);
    const v2 = {'ai_tools', 'video', 'music', 'vpn', 'other'};
    for (final category in PlatformCategory.values) {
      final p = await env.platforms.addCustom(
        name: category.name,
        category: category,
      );
      expect(p.category, category);
      final row = await (env.db.select(
        env.db.customPlatforms,
      )..where((t) => t.id.equals(p.id))).getSingle();
      final json = CustomPlatformDto.fromRow(
        row,
        userId: 'user',
      ).toRemoteJson();
      expect(
        json['category'],
        v2.contains(category.wireValue) ? category.wireValue : 'other',
      );
      final dto = CustomPlatformDto.fromRemoteJson({
        ...json,
        'updated_at': '2026-01-01T00:00:00Z',
      });
      expect(
        dto
            .toLocalCompanion(
              syncedAt: env.clock.now(),
              existingCategory: category,
            )
            .category
            .value,
        category,
      );
    }
    expect(
      SubscriptionCategory.read({'priceMinor', 'category:future'}),
      isNull,
    );
    expect(
      SubscriptionCategory.merge({'category:future'}, {'planName'}),
      contains('category:future'),
    );
  });

  test('manual choice survives real SQLite close/reopen, edits and DTO sync without changing siblings', () async {
    final dir = await Directory.systemTemp.createTemp('subtrack_category_test');
    final file = File('${dir.path}/test.sqlite');
    final clock = TestClock(DateTime.utc(2026, 12, 17));
    late AppDatabase db;
    late DriftPlatformRepository platforms;
    late DriftSubscriptionRepository subscriptions;
    void open() {
      db = AppDatabase(NativeDatabase(file));
      platforms = DriftPlatformRepository(
        db: db,
        loadBuiltIns: () async => const [chatgpt],
        clock: clock,
      );
      subscriptions = DriftSubscriptionRepository(
        db: db,
        platforms: platforms,
        clock: clock,
        today: () => Stream.value(clock.today()),
      );
    }

    open();
    addTearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    final accounts = DriftAccountRepository(
      db: db,
      sessionCleaner: FakeSessionCleaner(),
      clock: clock,
    );
    final custom = await platforms.addCustom(
      name: 'ChatGPT+',
      category: PlatformCategory.design,
      iconEmoji: '🎨',
    );
    final a = await accounts.create(platformId: custom.id, label: '独立账号');
    final b = await accounts.create(platformId: chatgpt.id, label: '内置');
    final model = SubscriptionFormModel(today: clock.today())
      ..priceText = '12.40'
      ..note = '保留'
      ..useGlobalReminders = false
      ..offsets = {7, 1}
      ..categoryOverride = PlatformCategory.cloudStorage;
    final original = await subscriptions.upsert(
      model.toDraft(accountId: a.id, today: clock.today()),
    );
    final sibling = await subscriptions.upsert(
      model.toDraft(accountId: a.id, today: clock.today()),
    );
    final builtIn = await subscriptions.upsert(
      model.toDraft(accountId: b.id, today: clock.today()),
    );
    await subscriptions.setCategory(original.id, PlatformCategory.productivity);
    await subscriptions.setCategory(original.id, PlatformCategory.membership);
    await subscriptions.setCategory(builtIn.id, PlatformCategory.other);
    await db.close();
    open();
    final views = await subscriptions.watchHome().first;
    final view = views.singleWhere((v) => v.subscription.id == original.id);
    expect(view.category, PlatformCategory.membership);
    expect(view.platform.category, PlatformCategory.design);
    expect(view.platform.iconEmoji, '🎨');
    expect(view.account.id, a.id);
    expect(view.account.label, a.label);
    expect(view.subscription.reminderOffsets, [7, 1]);
    expect(view.subscription.note, '保留');
    expect(view.subscription.priceMinor, 1240);
    expect(matchesQuery(view, '购物'), isTrue);
    expect(
      views.singleWhere((v) => v.subscription.id == sibling.id).category,
      PlatformCategory.cloudStorage,
    );
    expect(
      views.singleWhere((v) => v.subscription.id == builtIn.id).category,
      PlatformCategory.other,
    );
    final edit = SubscriptionFormModel.fromSubscription(
      view.subscription,
      today: clock.today(),
    );
    expect(edit.categoryOverride, PlatformCategory.membership);
    edit.planName = 'Pro';
    await subscriptions.upsert(
      edit.toDraft(accountId: a.id, today: clock.today()),
    );
    final row = await (db.select(
      db.subscriptions,
    )..where((s) => s.id.equals(original.id))).getSingle();
    final json = SubscriptionDto.fromRow(row, userId: 'user').toRemoteJson();
    final pulled = SubscriptionDto.fromRemoteJson({
      ...json,
      'updated_at': '2026-12-17T11:00:00Z',
    });
    expect(pulled.manualFields.where((s) => s.startsWith('category:')), [
      'category:membership',
    ]);
    expect(pulled.manualFields, containsAll(['priceMinor', 'planName']));
    expect(pulled.reminderOffsets, [7, 1]);
    expect(pulled.planName, 'Pro');
    expect(pulled.note, '保留');
  });
}
