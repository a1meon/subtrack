import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/field_conflict.dart';
import '../../../shared/widgets/app_button.dart';
import '../../accounts/view/conflict_row.dart';
import '../read_failure.dart';

/// ⑤ 失败与降级 (docs/design/04 §4): message and actions per failure.
/// Every failure offers「手动填写」.
class ReadFailureView extends StatelessWidget {
  const ReadFailureView({
    super.key,
    required this.failure,
    required this.platformName,
    required this.onRetry,
    required this.onRelogin,
    required this.onManual,
    required this.onClose,
    required this.onKeepAccount,
  });

  final ReadFailure failure;
  final String platformName;
  final VoidCallback onRetry;
  final VoidCallback onRelogin;
  final VoidCallback onManual;

  /// 「稍后重试」/「取消」.
  final VoidCallback onClose;

  /// 「仍保存账号」 (no subscription).
  final VoidCallback onKeepAccount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final (title, message) = readFailureText(failure, platformName);
    final manual = AppButton(
      label: failure == ReadFailure.ruleError ? '手动填写（推荐）' : '手动填写',
      large: true,
      expand: true,
      onPressed: onManual,
    );
    final manualPrimary = AppButton.primary(
      label: failure == ReadFailure.ruleError ? '手动填写（推荐）' : '手动填写',
      large: true,
      expand: true,
      onPressed: onManual,
    );
    final List<Widget> actions = switch (failure) {
      ReadFailure.timeout || ReadFailure.loginUnavailable => [
        AppButton.primary(
          label: '重试',
          large: true,
          expand: true,
          onPressed: onRetry,
        ),
        manual,
      ],
      ReadFailure.ruleError => [
        manualPrimary,
        AppButton(label: '稍后重试', large: true, expand: true, onPressed: onClose),
      ],
      ReadFailure.noSubscription => [
        AppButton.primary(
          label: '仍保存账号',
          large: true,
          expand: true,
          onPressed: onKeepAccount,
        ),
        AppButton(label: '取消', large: true, expand: true, onPressed: onClose),
        AppButton(
          label: '手动填写',
          variant: AppButtonVariant.text,
          expand: true,
          onPressed: onManual,
        ),
      ],
      ReadFailure.needsLogin => [
        AppButton.primary(
          label: '重新登录',
          large: true,
          expand: true,
          onPressed: onRelogin,
        ),
        manual,
      ],
      ReadFailure.unsupported => [manualPrimary],
    };
    final (icon, fg, bg) = switch (failure) {
      ReadFailure.noSubscription => (
        Icons.info_outline_rounded,
        c.textSecondary,
        c.bgSubtle,
      ),
      ReadFailure.ruleError || ReadFailure.unsupported => (
        Icons.build_circle_outlined,
        c.warningFg,
        c.warningBg,
      ),
      _ => (Icons.wifi_off_rounded, c.dangerFg, c.dangerBg),
    };
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(t.space.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                  child: Icon(icon, size: 30, color: fg),
                ),
              ),
              SizedBox(height: t.space.s4),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: t.text.title2,
                ),
              ),
              SizedBox(height: t.space.s2),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: t.text.callout.copyWith(color: c.textSecondary),
                ),
              ),
              SizedBox(height: t.space.s6),
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) SizedBox(height: t.space.s2),
                actions[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Saved, but some manually edited fields differ from the read values:
/// the user picks「用读取的 / 保留我的」for each before finishing.
class ReadSavedView extends StatefulWidget {
  const ReadSavedView({
    super.key,
    required this.conflicts,
    required this.onDone,
  });

  final List<FieldConflict> conflicts;
  final VoidCallback onDone;

  @override
  State<ReadSavedView> createState() => _ReadSavedViewState();
}

class _ReadSavedViewState extends State<ReadSavedView> {
  late List<FieldConflict> _open = widget.conflicts;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        t.space.s5,
        t.space.s6,
        t.space.s5,
        t.space.s6,
      ),
      children: [
        Semantics(
          header: true,
          child: Text('已保存，有几项需要你确认', style: t.text.title2),
        ),
        SizedBox(height: t.space.s1),
        Text(
          '这些项你之前手动改过，读取结果不会直接覆盖。',
          style: t.text.subhead.copyWith(color: t.colors.textSecondary),
        ),
        for (final c in _open)
          ConflictRow(
            conflict: c,
            onResolved: () => setState(
              () => _open = [
                for (final x in _open)
                  if (x != c) x,
              ],
            ),
          ),
        SizedBox(height: t.space.s5),
        AppButton.primary(
          label: _open.isEmpty ? '完成' : '稍后再说',
          large: true,
          expand: true,
          onPressed: widget.onDone,
        ),
      ],
    );
  }
}
