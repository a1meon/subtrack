import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/field_conflict.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_button.dart';
import '../../accounts/view/conflict_row.dart';
import '../read_failure.dart';
import 'browser_login_actions.dart';

/// ⑤ 失败与降级 (V2.1 Editorial & Frameless Craft):
/// Restrained borderless icon block, clear reason, solid primary action, and
/// soft borderless fallback actions.
class ReadFailureView extends StatelessWidget {
  const ReadFailureView({
    super.key,
    required this.failure,
    required this.platform,
    required this.onRetry,
    required this.onRelogin,
    required this.onManual,
    required this.onClose,
    required this.onKeepAccount,
  });

  final ReadFailure failure;
  final Platform platform;
  final VoidCallback onRetry;
  final VoidCallback onRelogin;
  final VoidCallback onManual;

  /// 「稍后重试」/「返回」.
  final VoidCallback onClose;

  /// 「仍保存账号」 (no subscription).
  final VoidCallback onKeepAccount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final (title, message) = readFailureText(failure, platform.name);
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
        AppButton(
          label: '返回',
          variant: AppButtonVariant.text,
          expand: true,
          onPressed: onClose,
        ),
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
      ReadFailure.unsupported => [
        manualPrimary,
        AppButton(label: '返回', large: true, expand: true, onPressed: onClose),
      ],
    };
    final (icon, fg) = switch (failure) {
      ReadFailure.noSubscription => (
        Icons.info_outline_rounded,
        c.textSecondary,
      ),
      ReadFailure.ruleError ||
      ReadFailure.unsupported => (Icons.build_circle_outlined, c.warningFg),
      _ => (Icons.wifi_off_rounded, c.textSecondary),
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
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: c.bgSubtle,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 24, color: fg),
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
              if (failure == ReadFailure.loginUnavailable ||
                  failure == ReadFailure.needsLogin) ...[
                BrowserLoginActions(platform: platform),
                SizedBox(height: t.space.s3),
              ],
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
/// frameless hairline list with single-layer choice controls.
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
    final c = t.colors;
    final hPad = t.isDesktop ? 28.0 : 20.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(hPad, t.space.s5, hPad, t.space.s4),
            children: [
              Semantics(
                header: true,
                child: Text('确认冲突项', style: t.text.title1),
              ),
              SizedBox(height: t.space.s4),
              if (_open.isNotEmpty) const Divider(),
              for (var i = 0; i < _open.length; i++) ...[
                if (i > 0) const Divider(),
                ConflictRow(
                  conflict: _open[i],
                  onResolved: () => setState(
                    () => _open = [
                      for (final x in _open)
                        if (x != _open[i]) x,
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            hPad,
            t.space.s3,
            hPad,
            t.space.s4 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: c.bgCanvas,
            border: Border(
              top: BorderSide(
                color: c.borderHairline,
                width: t.isDesktop ? 1 : 0.5,
              ),
            ),
          ),
          child: AppButton.primary(
            label: _open.isEmpty ? '完成' : '稍后再说',
            large: true,
            expand: true,
            onPressed: widget.onDone,
          ),
        ),
      ],
    );
  }
}
