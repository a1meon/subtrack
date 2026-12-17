import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_tokens.dart';
import '../../domain/entities/read_status.dart';

/// Account connection states (docs/design/02 §5 `ConnectionChip`).
enum AccountConnection { connected, needsLogin, failed, manual, reading }

/// Maps the account's local [ReadStatus] to a chip state.
AccountConnection connectionStateFor(
  ReadStatus status, {
  bool reading = false,
}) {
  if (reading) return AccountConnection.reading;
  return switch (status) {
    ReadStatus.ok => AccountConnection.connected,
    ReadStatus.needsLogin => AccountConnection.needsLogin,
    ReadStatus.ruleError => AccountConnection.failed,
    ReadStatus.never || ReadStatus.unsupported => AccountConnection.manual,
  };
}

/// "● 已连接" style pill: coloured dot + text on `bg.subtle`.
class ConnectionChip extends StatelessWidget {
  const ConnectionChip({super.key, required this.state});

  final AccountConnection state;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final (dot, label) = switch (state) {
      AccountConnection.connected => (c.okFg, '已连接'),
      AccountConnection.needsLogin => (c.warningSolid, '需重新登录'),
      AccountConnection.failed => (c.dangerSolid, '读取失败'),
      AccountConnection.manual => (c.textTertiary, '手动记录'),
      AccountConnection.reading => (c.accent, '读取中…'),
    };
    return Semantics(
      label: '连接状态：$label',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: t.space.s2, vertical: 3),
        decoration: BoxDecoration(
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(t.radius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state == AccountConnection.reading)
              SizedBox.square(
                dimension: 8,
                child: CircularProgressIndicator(strokeWidth: 1.5, color: dot),
              )
            else
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
            const SizedBox(width: 5),
            Text(
              label,
              style: t.text.caption.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
