import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../../settings/sync_format.dart';
import '../home_controller.dart';

/// Compact sync status line under the title / in Mac sidebar / in Settings
/// (docs/design/04 §1, §6, §7).
class SyncStatusText extends ConsumerWidget {
  const SyncStatusText({super.key, this.style, this.onTap});

  final TextStyle? style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final c = t.colors;
    final state = ref.watch(syncStateProvider).value;
    final now = ref.watch(clockProvider).now();
    final (text, icon, toneColor) = switch (state) {
      null => ('', null, null),
      SyncNotConfigured() => (
        '未配置，仅本地使用',
        Icons.phone_iphone_rounded,
        c.textTertiary,
      ),
      SyncSignedOut() => (
        '未登录 · 仅存本机',
        Icons.phone_iphone_rounded,
        c.textTertiary,
      ),
      SyncIdle(:final lastSyncedAt) => (
        formatLastSyncedCompact(lastSyncedAt, now),
        Icons.check_rounded,
        c.textTertiary,
      ),
      SyncSyncing() => ('正在同步…', Icons.sync_rounded, c.accent),
      SyncOffline() => ('离线', Icons.wifi_off_rounded, c.textSecondary),
      SyncError() => ('同步失败', Icons.error_outline_rounded, c.dangerFg),
      SyncCloudUnavailable() => ('云端不可用', Icons.cloud_off_rounded, c.warningFg),
    };
    final s =
        style ?? t.text.footnote.copyWith(color: toneColor ?? c.textTertiary);
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          ExcludeSemantics(
            child: Icon(icon, size: (s.fontSize ?? 13) + 1, color: s.color),
          ),
          SizedBox(width: t.space.s1),
        ],
        Flexible(
          child: Text(text, style: s, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    final child = onTap == null
        ? row
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(t.radius.xs),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: t.space.s1 / 2),
              child: row,
            ),
          );
    return Semantics(liveRegion: true, button: onTap != null, child: child);
  }
}
