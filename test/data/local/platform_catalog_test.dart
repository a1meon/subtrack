import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/data/local/platform_catalog_entry.dart';
import 'package:subtrack/data/local/platform_catalog_loader.dart';
import 'package:subtrack/domain/entities/platform_category.dart';
import 'package:subtrack/domain/entities/read_channel.dart';

void main() {
  group('V2 Quick-Add Platform Catalog (assets/platforms.json)', () {
    late List<PlatformCatalogEntry> entries;

    setUpAll(() {
      final raw = File('assets/platforms.json').readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      expect(decoded['schema'], 2);
      entries = PlatformCatalogLoader.parseJsonString(raw);
    });

    test(
      'contains unique valid entries across all 4 main categories + other',
      () {
        expect(entries.length, greaterThanOrEqualTo(25));

        final ids = <String>{};
        final hexPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');
        final pubspec = File('pubspec.yaml').readAsStringSync();

        for (final e in entries) {
          expect(
            ids.add(e.platformId),
            isTrue,
            reason: 'duplicate ${e.platformId}',
          );
          expect(e.displayName.trim(), isNotEmpty);
          expect(e.monogram.trim(), isNotEmpty);
          expect(hexPattern.hasMatch(e.color.light), isTrue);
          expect(hexPattern.hasMatch(e.color.dark), isTrue);
          expect(
            e.planPresets,
            isNotEmpty,
            reason: '${e.platformId} needs presets',
          );

          // Every built-in L2 rule platform must have a bundled rule asset.
          if (e.supportsInAppRead && e.readChannel == null) {
            expect(
              File('rules/${e.platformId}.json').existsSync(),
              isTrue,
              reason: 'missing rules/${e.platformId}.json',
            );
            expect(
              pubspec.contains('rules/${e.platformId}.json'),
              isTrue,
              reason: 'pubspec.yaml missing rules/${e.platformId}.json',
            );
            expect(e.ruleVersion, greaterThanOrEqualTo(1));
          }

          // Converts cleanly to domain Platform entity.
          final platform = e.toPlatform();
          expect(platform.id, e.platformId);
          expect(platform.category, e.category);
          expect(platform.readChannel, e.readChannel);
          expect(platform.planPresets, e.planPresets);
          expect(platform.supportsWebReader, e.supportsInAppRead);
        }

        // Verify all 4 main categories + other are populated.
        for (final cat in PlatformCategory.values) {
          final filtered = PlatformCatalogLoader.filterByCategory(entries, cat);
          expect(
            filtered,
            isNotEmpty,
            reason: 'category $cat must not be empty',
          );
        }
        expect(
          PlatformCatalogLoader.filterByCategory(entries, null).length,
          entries.length,
        );
      },
    );

    test('includes all 9 built-in L2 platforms, DeepSeek api_key, VPN sub_url, and V2Board', () {
      final byId = {for (final e in entries) e.platformId: e};

      for (final l2Id in const [
        'chatgpt',
        'claude',
        'runninghub',
        'cursor',
        'midjourney',
        'perplexity',
        'netflix',
        'bilibili',
        'spotify',
      ]) {
        expect(byId[l2Id], isNotNull, reason: 'missing L2 platform $l2Id');
        expect(byId[l2Id]!.supportsInAppRead, isTrue);
      }

      expect(byId['deepseek']?.readChannel, ReadChannel.apiKey);
      expect(byId['deepseek']?.category, PlatformCategory.aiTools);
      expect(byId['vpn_sub_url']?.readChannel, ReadChannel.subUrl);
      expect(byId['vpn_sub_url']?.category, PlatformCategory.vpn);
      expect(byId['v2board_panel']?.readChannel, ReadChannel.tplV2board);
      expect(byId['v2board_panel']?.category, PlatformCategory.vpn);
      expect(byId['taobao_88vip']?.category, PlatformCategory.other);
      expect(byId['apple_one']?.category, PlatformCategory.other);
    });

    test('normalizes legacy schema v1 catalog categories (ai -> ai_tools, storage -> other)', () {
      const legacyJson = '''
      {
        "schema": 1,
        "platforms": [
          {
            "platformId": "legacy_ai",
            "displayName": "Legacy AI",
            "monogram": "LA",
            "color": { "light": "#10A37F", "dark": "#0E8F70" },
            "category": "ai"
          },
          {
            "platformId": "legacy_drive",
            "displayName": "Legacy Drive",
            "monogram": "LD",
            "color": { "light": "#2563EB", "dark": "#3B6FE0" },
            "category": "storage"
          }
        ]
      }
      ''';
      final parsed = PlatformCatalogLoader.parseJsonString(legacyJson);
      expect(parsed[0].category, PlatformCategory.aiTools);
      expect(parsed[1].category, PlatformCategory.other);
    });
  });
}
