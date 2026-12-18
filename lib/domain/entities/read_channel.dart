import 'package:json_annotation/json_annotation.dart';

/// Read channel type enum for built-in or custom platforms
/// (docs/architecture.md §3.1, §3.3, §4, `0002` SQL).
///
/// SECURITY: Stores ONLY the channel type enum. NEVER store any subscription
/// URL, API key, cookie, token, or password in this field.
enum ReadChannel {
  @JsonValue('sub_url')
  subUrl('sub_url'),
  @JsonValue('tpl_v2board')
  tplV2board('tpl_v2board'),
  @JsonValue('tpl_sspanel')
  tplSspanel('tpl_sspanel'),
  @JsonValue('api_key')
  apiKey('api_key');

  const ReadChannel(this.wireValue);

  /// Canonical SQL / JSON wire value.
  final String wireValue;

  /// Parses [raw] to a [ReadChannel], or `null` when null/empty/unknown.
  static ReadChannel? tryFromWire(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    return switch (normalized) {
      'sub_url' || 'suburl' => ReadChannel.subUrl,
      'tpl_v2board' || 'tplv2board' => ReadChannel.tplV2board,
      'tpl_sspanel' || 'tplsspanel' => ReadChannel.tplSspanel,
      'api_key' || 'apikey' => ReadChannel.apiKey,
      _ => null,
    };
  }

  /// Strictly parses [raw] to a [ReadChannel], throwing [FormatException] on
  /// unrecognized values.
  static ReadChannel fromWire(String raw) {
    final parsed = tryFromWire(raw);
    if (parsed == null) {
      throw FormatException('Unsupported read_channel: $raw');
    }
    return parsed;
  }
}

/// Whether a custom platform is read by signing in to its own panel: only
/// `tpl_v2board`, and only once the panel address is known.
bool readsFromPanel(ReadChannel? channel, String? homepageUrl) =>
    channel == ReadChannel.tplV2board &&
    (homepageUrl?.trim().isNotEmpty ?? false);

/// Nullable JSON converter for [ReadChannel].
class ReadChannelJsonConverter implements JsonConverter<ReadChannel?, Object?> {
  const ReadChannelJsonConverter();

  @override
  ReadChannel? fromJson(Object? json) =>
      json is String ? ReadChannel.tryFromWire(json) : null;

  @override
  String? toJson(ReadChannel? object) => object?.wireValue;
}
