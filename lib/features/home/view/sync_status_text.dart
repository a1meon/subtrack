import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/sync_state.dart';
import '../home_controller.dart';

/// "刚刚同步" / "正在同步…" / "仅存本机" line under the title (04 §1).
class SyncStatusText extends ConsumerWidget {
  const SyncStatusText({super.key, this.style});

  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final state = ref.watch(syncStateProvider).value;
    final (text, icon) = switch (state) {
      null => ('', null),
      SyncSignedOut() => ('仅存本机 · 未开启云同步', Icons.phone_iphone_rounded),
      SyncIdle() => ('刚刚同步', Icons.check_rounded),
      SyncSyncing() => ('正在同步…', Icons.sync_rounded),
      SyncError() => ('同步失败', Icons.error_outline_rounded),
      SyncCloudUnavailable() => ('云端不可用', Icons.cloud_off_rounded),
    };
    final s = style ?? t.text.footnote.copyWith(color: t.colors.textTertiary);
    return Semantics(
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: (s.fontSize ?? 13) + 1, color: s.color),
            SizedBox(width: t.space.s1),
          ],
          Flexible(child: Text(text, style: s)),
        ],
      ),
    );
  }
}
