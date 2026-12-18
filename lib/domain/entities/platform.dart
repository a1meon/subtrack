import 'package:freezed_annotation/freezed_annotation.dart';

import 'plan_preset.dart';
import 'platform_category.dart';
import 'read_channel.dart';

part 'platform.freezed.dart';

/// A platform in the catalog: built-in (ChatGPT, Claude, RunningHub…) or
/// user-created (docs/architecture.md §3.1).
@freezed
abstract class Platform with _$Platform {
  const factory Platform({
    /// Stable slug for built-ins (e.g. `chatgpt`); uuid for custom ones.
    required String id,
    required String name,

    /// Monogram icon text, e.g. `RH` (docs/design/03).
    required String monogram,

    /// Monogram background `#RRGGBB` in light / dark mode.
    required String colorLight,
    required String colorDark,

    /// Always null in phase one (§16.7).
    String? iconUrl,

    /// User-picked emoji; synced with custom platforms.
    String? iconEmoji,

    /// User-picked image; local only, never synced.
    String? localIconPath,
    String? homepageUrl,
    @Default(PlatformCategory.other) PlatformCategory category,

    /// Optional V2 read channel type enum (`sub_url`, `tpl_v2board`,
    /// `tpl_sspanel`, `api_key`). NEVER stores URLs, API keys, or secrets.
    ReadChannel? readChannel,

    /// Built-in / OTA catalog plan presets (never synced to `custom_platforms`).
    @Default(<PlanPreset>[]) List<PlanPreset> planPresets,

    /// Whether an L2 WebView reader rule exists for this platform.
    @Default(false) bool supportsWebReader,

    /// User-created platform.
    @Default(false) bool isCustom,
  }) = _Platform;
}
