import '../../domain/value_objects/local_date.dart';
import '../../shared/format.dart';

/// Formats [lastSyncedAt] relative to [now] for the detail row in settings:
/// "尚未同步" / "刚刚" / "5 分钟前" / "今天 09:12" / "昨天 18:30" / "12月15日 09:12".
String formatLastSyncedDetail(DateTime? lastSyncedAt, DateTime now) {
  if (lastSyncedAt == null) return '尚未同步';
  final localAt = lastSyncedAt.toLocal();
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

/// Formats [lastSyncedAt] relative to [now] for compact status lines (home
/// header / Mac sidebar): "已同步" / "刚刚同步" / "5 分钟前同步" / "上次同步 今天 09:12".
String formatLastSyncedCompact(DateTime? lastSyncedAt, DateTime now) {
  if (lastSyncedAt == null) return '已同步';
  final localAt = lastSyncedAt.toLocal();
  final localNow = now.toLocal();
  final diff = localNow.difference(localAt);
  if (!diff.isNegative && diff < const Duration(minutes: 1)) {
    return '刚刚同步';
  }
  if (!diff.isNegative && diff < const Duration(hours: 1)) {
    return '${diff.inMinutes} 分钟前同步';
  }
  return '上次同步 ${formatTimestamp(localAt, LocalDate.fromDateTime(localNow))}';
}
