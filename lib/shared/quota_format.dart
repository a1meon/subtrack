import '../app/env.dart';
import '../domain/entities/platform.dart';
import '../domain/entities/quota_unit.dart';
import '../domain/entities/read_channel.dart';
import '../domain/entities/subscription.dart';
import '../domain/value_objects/money.dart';
import 'format.dart';

/// Exact binary byte units (KiB / MiB / GiB / TiB displayed as KB/MB/GB/TB).
const int bytesPerKb = 1024;
const int bytesPerMb = 1024 * 1024;
const int bytesPerGb = 1024 * 1024 * 1024;
const int bytesPerTb = 1024 * 1024 * 1024 * 1024;

/// Formats a non-negative byte count into compact GB / TB / MB / KB text.
String formatBytes(int bytes) {
  final safe = bytes < 0 ? 0 : bytes;
  if (safe >= bytesPerTb) {
    return '${_trimTrailingZero(safe / bytesPerTb)} TB';
  }
  if (safe >= bytesPerGb) {
    return '${_trimTrailingZero(safe / bytesPerGb)} GB';
  }
  if (safe >= bytesPerMb) {
    return '${_trimTrailingZero(safe / bytesPerMb)} MB';
  }
  if (safe >= bytesPerKb) {
    return '${_trimTrailingZero(safe / bytesPerKb)} KB';
  }
  return '$safe B';
}

String _trimTrailingZero(double value) {
  if (value >= 100) return value.round().toString();
  final fixed = value.toStringAsFixed(1);
  return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
}

/// Computes remaining VPN traffic bytes from [quotaUsed] and [quotaTotal].
int remainingQuotaBytes(int? quotaUsed, int quotaTotal) {
  final used = (quotaUsed ?? 0).clamp(0, quotaTotal);
  return (quotaTotal - used).clamp(0, quotaTotal);
}

/// Formats a concise V2 quota summary for [Subscription], or null when unset.
///
/// Aligns strictly with W2 backend adapters:
/// - `bytes` (`VpnSubUrlReaderAdapter`): `quotaUsed` is consumed bytes and
///   `quotaTotal` is total capacity -> displays `余 <remaining> / <total>`.
/// - `balanceMinor` (`DeepSeekBalanceReaderAdapter`): remaining prepaid
///   balance is stored in `quotaTotal` (with `quotaUsed == null`) -> displays
///   `余额 <money>`.
/// - `credits`: displays `余 <remaining> / <total> 点` or `余 <total> 点`.
String? formatQuotaSummary(Subscription s) {
  final unit = s.quotaUnit;
  if (unit == null) return null;
  switch (unit) {
    case QuotaUnit.bytes:
      final total = s.quotaTotal;
      if (total != null && total > 0) {
        final remaining = remainingQuotaBytes(s.quotaUsed, total);
        return '余 ${formatBytes(remaining)} / ${formatBytes(total)}';
      }
      final used = s.quotaUsed;
      if (used != null) return '已用 ${formatBytes(used)}';
      return null;
    case QuotaUnit.balanceMinor:
      final currency = s.quotaCurrency;
      final balance = s.quotaTotal ?? s.quotaUsed;
      if (currency == null || balance == null) return null;
      return '余额 ${formatMoney(Money(priceMinor: balance, currency: currency))}';
    case QuotaUnit.credits:
      final total = s.quotaTotal;
      final used = s.quotaUsed;
      if (total != null && total > 0) {
        if (used != null) {
          final remaining = (total - used).clamp(0, total);
          return '余 $remaining / $total 点';
        }
        return '余额 $total 点';
      }
      if (used != null) return '已用 $used 点';
      return null;
  }
}

/// Whether [platform] reads via an on-device L1 direct secret
/// (`DirectSecretVault`: VPN `sub_url` or DeepSeek `api_key`).
bool supportsDirectSecret(Platform platform) =>
    directSecretChannelFor(platform) != null;

/// Returns the [DirectSecretVault] channel for [platform], or `null` if it
/// does not use L1 direct secret reads.
ReadChannel? directSecretChannelFor(Platform platform) {
  if (AppEnv.manualEntryOnly) return null;
  final channel = platform.readChannel;
  if (channel == ReadChannel.subUrl || channel == ReadChannel.apiKey) {
    return channel;
  }
  if (platform.id == 'deepseek') return ReadChannel.apiKey;
  return null;
}

/// User-facing Chinese label for [ReadChannel].
String readChannelLabel(ReadChannel channel) => switch (channel) {
  ReadChannel.subUrl => '订阅链接',
  ReadChannel.tplV2board => 'V2Board 面板',
  ReadChannel.tplSspanel => 'SSPanel 面板',
  ReadChannel.apiKey => 'API Key',
};

/// Masks a stored secret so UI and logs NEVER show raw passwords, full VPN
/// subscription URLs, or full API keys.
String maskSecretSummary(String secret, {required ReadChannel channel}) {
  final trimmed = secret.trim();
  if (trimmed.isEmpty) return '未配置';
  switch (channel) {
    case ReadChannel.subUrl:
      final uri = Uri.tryParse(trimmed);
      final host = uri?.host.trim() ?? '';
      if (uri != null &&
          uri.scheme.toLowerCase() == 'https' &&
          host.isNotEmpty) {
        return 'https://$host/•••';
      }
      return '已配置订阅链接 · 仅本机';
    case ReadChannel.apiKey:
      if (trimmed.length >= 10) {
        final head = trimmed.substring(0, 3);
        final tail = trimmed.substring(trimmed.length - 4);
        return '$head••••$tail';
      }
      return '•••• 已配置';
    case ReadChannel.tplV2board:
    case ReadChannel.tplSspanel:
      return '已配置 · 仅本机';
  }
}
