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

    test('contains 36 unique platforms across ten primary categories', () {
      expect(entries.length, 36);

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

      const expected = {
        PlatformCategory.aiTools: [
          'chatgpt',
          'claude',
          'perplexity',
          'deepseek',
          'gemini',
          'poe',
        ],
        PlatformCategory.video: [
          'netflix',
          'bilibili',
          'youtube_premium',
          'disney_plus',
          'apple_tv_plus',
          'tencent_video',
          'iqiyi',
          'youku',
        ],
        PlatformCategory.music: [
          'spotify',
          'apple_music',
          'netease_music',
          'qq_music',
        ],
        PlatformCategory.vpn: [
          'vpn_sub_url',
          'v2board_panel',
          'mullvad',
          'tailscale',
          'expressvpn',
        ],
        PlatformCategory.design: ['midjourney', 'runninghub'],
        PlatformCategory.development: ['cursor', 'github_copilot'],
        PlatformCategory.cloudStorage: ['icloud_plus', 'baidu_netdisk'],
        PlatformCategory.productivity: ['notion', 'microsoft_365', 'setapp'],
        PlatformCategory.membership: ['taobao_88vip', 'jd_plus', 'apple_one'],
        PlatformCategory.security: ['1password'],
        PlatformCategory.other: <String>[],
      };
      expect(expected.keys, unorderedEquals(PlatformCategory.values));
      for (final cat in PlatformCategory.values) {
        final filtered = PlatformCatalogLoader.filterByCategory(entries, cat);
        expect(
          filtered.map((p) => p.platformId),
          unorderedEquals(expected[cat]!),
        );
      }
      expect(
        PlatformCatalogLoader.filterByCategory(entries, null).length,
        entries.length,
      );
    });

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
      expect(byId['taobao_88vip']?.category, PlatformCategory.membership);
      expect(byId['apple_one']?.category, PlatformCategory.membership);
    });

    test('cached older catalogs keep verified metadata and bundled categories by ID', () {
      final cursor = entries.firstWhere((e) => e.platformId == 'cursor');
      final signed = cursor.copyWith(
        category: PlatformCategory.aiTools,
        ruleVersion: 42,
      );
      final merged = PlatformCatalogLoader.mergeVerified(entries, [
        signed,
        signed,
        signed.copyWith(platformId: 'new_id'),
      ]);
      expect(merged.length, 37);
      final updated = merged.singleWhere((e) => e.platformId == 'cursor');
      expect(updated.category, PlatformCategory.development);
      expect(updated.ruleVersion, 42);
      expect(merged.last.category, PlatformCategory.aiTools);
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
