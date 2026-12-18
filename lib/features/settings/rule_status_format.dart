import '../../domain/entities/platform.dart';
import '../../domain/value_objects/local_date.dart';
import '../../reader/rule_store.dart';
import '../../shared/format.dart';

const _fallbackPlatformNames = {
  'chatgpt': 'ChatGPT',
  'claude': 'Claude',
  'runninghub': 'RunningHub',
};

/// Formats concise built-in auto-read rule count for Settings › 关于,
/// e.g. `内置 9 平台`.
String formatSupportedAutoReadCount(
  Iterable<Platform> platforms, {
  RuleStoreStatus? status,
}) {
  if (status != null && status.versions.isNotEmpty) {
    return '内置 ${status.versions.length} 平台';
  }
  final ids = <String>{
    for (final p in platforms)
      if (p.supportsWebReader && p.readChannel == null) p.id,
  };
  final count = ids.isNotEmpty
      ? ids.length
      : RuleStore.defaultBundledPlatformIds.length;
  return '内置 $count 平台';
}

/// Formats active reader rule versions, e.g.
/// `ChatGPT v1 · Claude v1 · RunningHub v1`.
String formatRuleVersions(
  RuleStoreStatus? status, {
  Iterable<Platform> platforms = const [],
}) {
  if (status == null) return '加载中…';
  if (status.versions.isEmpty) return '暂无规则';
  final names = {for (final p in platforms) p.id: p.name};
  return status.versions.entries
      .map((e) {
        final name = names[e.key] ?? _fallbackPlatformNames[e.key] ?? e.key;
        return '$name v${e.value}';
      })
      .join(' · ');
}

/// Formats [RuleStoreStatus.lastCheckedAt] (UTC) in local time relative to
/// [now]: "尚未检查" / "刚刚" / "5 分钟前" / "今天 09:12" / "昨天 18:30" /
/// "12月15日 09:12".
String formatRuleLastChecked(DateTime? lastCheckedAt, DateTime now) {
  if (lastCheckedAt == null) return '尚未检查';
  final localAt = lastCheckedAt.toLocal();
  final localNow = now.toLocal();
  final diff = localNow.difference(localAt);
  if (!diff.isNegative && diff < const Duration(minutes: 1)) {
    return '刚刚';
  }
  if (!diff.isNegative && diff < const Duration(hours: 1)) {
    return '${diff.inMinutes} 分钟前';
  }
  return formatTimestamp(localAt, LocalDate.fromDateTime(localNow));
}

/// User-facing Chinese feedback for a manual [RuleStore.checkForUpdates]
/// result.
String describeRuleRefreshReport(RuleRefreshReport report) {
  if (report.skippedReason == 'fake_data') {
    return '读取规则已是最新';
  }
  if (report.skippedReason == 'no_remote_fetcher' ||
      report.skippedReason == 'missing_public_key') {
    return '当前使用内置读取规则';
  }
  if (report.skippedReason == 'network_error' ||
      report.skippedReason == 'http_error') {
    return '检查规则更新失败，请检查网络后重试';
  }
  if (report.indexRejected) {
    return '规则签名校验失败，已保留当前规则';
  }
  final updated = report.updatedPlatforms.length;
  final rejected = report.rejectedPlatforms.length;
  if (updated > 0 && rejected > 0) {
    return '已更新 $updated 个平台规则，另有 $rejected 个校验失败';
  }
  if (updated > 0) {
    return '已更新 $updated 个平台的读取规则';
  }
  if (rejected > 0) {
    return '部分规则校验失败，请稍后重试';
  }
  return '读取规则已是最新';
}
