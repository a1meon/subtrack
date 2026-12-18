import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../data/repositories/app_update_models.dart';
import '../../../data/repositories/app_update_state.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/toast.dart';

/// User-facing label for an [UpdateSource] mirror.
String updateSourceLabel(UpdateSource source) => switch (source) {
  UpdateSource.cnb => 'CNB',
  UpdateSource.gitee => 'Gitee',
  UpdateSource.github => 'GitHub',
};

/// Concise status summary for all 8 [AppUpdateState] variants shown in Settings.
String describeAppUpdateState(AppUpdateState state) => switch (state) {
  AppUpdateIdle() => '点击检查更新',
  AppUpdateChecking() => '正在检查更新…',
  AppUpdateStateUpToDate(:final source) => '已是最新（${updateSourceLabel(source)}）',
  AppUpdateStateAvailable(:final release, :final isForceUpdate) =>
    isForceUpdate ? '需更新至 v${release.version}' : '发现新版本 v${release.version}',
  AppUpdateDownloading(:final progress) =>
    progress == null ? '正在下载更新…' : '正在下载 ${(progress * 100).round()}%',
  AppUpdateVerifying() => '正在校验安装包…',
  AppUpdateReadyToInstall(:final release) => 'v${release.version} 已就绪，可安装',
  AppUpdateError(:final message) => message.isEmpty ? '检查更新失败' : message,
};

/// Release page for a mirror download URL: all three mirrors serve
/// `…/releases/download/<tag>/<file>` and `…/releases/tag/<tag>`.
Uri? releasePageUrl(Uri asset) {
  final segments = asset.pathSegments;
  final i = segments.lastIndexOf('download');
  if (i < 1 || segments[i - 1] != 'releases' || i + 2 >= segments.length) {
    return null;
  }
  return Uri(
    scheme: asset.scheme,
    host: asset.host,
    pathSegments: [...segments.take(i), 'tag', segments[i + 1]],
  );
}

/// Opens the frosted-glass [AppUpdateDialog] bound to [appUpdateStateProvider].
Future<void> showAppUpdateDialog(
  BuildContext context, {
  bool isForceUpdate = false,
  bool? isMacOSOverride,
}) {
  final reduced = AppMotionV2.isReduced(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: !isForceUpdate,
    barrierLabel: '关闭更新弹窗',
    barrierColor: Colors.transparent,
    transitionDuration: reduced ? AppMotionV2.reduced : AppMotionV2.smooth,
    pageBuilder: (dialogContext, _, _) => AppUpdateDialog(
      initialForceUpdate: isForceUpdate,
      isMacOSOverride: isMacOSOverride,
    ),
    transitionBuilder: (ctx, animation, _, child) {
      final c = ctx.tokens.colors;
      final t = AppMotionV2.decel.transform(animation.value).clamp(0.0, 1.0);
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              ignoring: isForceUpdate,
              child: GestureDetector(
                onTap: isForceUpdate
                    ? null
                    : () => Navigator.of(ctx).maybePop(),
                child: Opacity(
                  opacity: t,
                  child: ColoredBox(color: c.scrim),
                ),
              ),
            ),
          ),
          FadeTransition(opacity: animation, child: child),
        ],
      );
    },
  );
}

/// Frosted-glass multi-source (CNB -> Gitee -> GitHub) app update modal.
class AppUpdateDialog extends ConsumerStatefulWidget {
  const AppUpdateDialog({
    super.key,
    this.initialForceUpdate = false,
    this.isMacOSOverride,
  });

  final bool initialForceUpdate;

  /// Optional platform override for deterministic widget tests.
  final bool? isMacOSOverride;

  @override
  ConsumerState<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends ConsumerState<AppUpdateDialog> {
  bool _openingInstaller = false;
  bool _dismissing = false;

  bool _isMacOS(BuildContext context) =>
      widget.isMacOSOverride ??
      (Theme.of(context).platform == TargetPlatform.macOS);

  /// macOS: the release page of the mirror the manifest came from. iOS: only
  /// TestFlight / App Store (§11.2), null when the manifest has neither.
  Uri? _externalUrlFor(BuildContext context, AppUpdateRelease release) {
    if (!_isMacOS(context)) return release.externalUpdateUrl;
    final asset =
        release.downloadUrls[release.source] ??
        release.downloadUrls.values.firstOrNull;
    return asset == null ? null : releasePageUrl(asset);
  }

  Future<void> _openExternal(AppUpdateRelease release) async {
    final url = _externalUrlFor(context, release);
    if (url == null) {
      showToast(context, '暂无可用的外部更新链接');
      return;
    }
    final ok = await ref
        .read(multiSourceUpdaterProvider)
        .openExternalUpdatePage(url);
    if (!mounted) return;
    if (!ok) {
      showToast(context, '无法打开更新页面，请稍后重试');
    }
  }

  Future<void> _dismiss(AppUpdateRelease release) async {
    if (_dismissing) return;
    setState(() => _dismissing = true);
    await ref.read(multiSourceUpdaterProvider).dismissVersion(release.version);
    if (!mounted) return;
    setState(() => _dismissing = false);
    await Navigator.of(context).maybePop();
  }

  Future<void> _openInstaller(String filePath) async {
    if (_openingInstaller) return;
    setState(() => _openingInstaller = true);
    final ok = await ref
        .read(multiSourceUpdaterProvider)
        .openInstaller(filePath);
    if (!mounted) return;
    setState(() => _openingInstaller = false);
    if (ok) {
      showToast(context, '已打开安装包，请拖拽至「应用程序」完成更新');
    } else {
      showToast(context, '打开安装包失败，请重试');
    }
  }

  /// Mounts the verified installer first: quitting alone would leave the user
  /// with nothing to install.
  Future<void> _quitForInstall(String filePath) async {
    if (_openingInstaller) return;
    setState(() => _openingInstaller = true);
    final updater = ref.read(multiSourceUpdaterProvider);
    final ok = await updater.openInstaller(filePath);
    if (ok) {
      await updater.quitForInstall();
    } else if (mounted) {
      showToast(context, '打开安装包失败，请重试');
    }
    if (mounted) setState(() => _openingInstaller = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final updater = ref.watch(multiSourceUpdaterProvider);
    final state =
        ref.watch(appUpdateStateProvider).value ?? updater.currentState;

    final isForced = switch (state) {
      AppUpdateStateAvailable(:final isForceUpdate) => isForceUpdate,
      _ => widget.initialForceUpdate,
    };

    final release = state.release;
    final radius = BorderRadius.circular(t.radius.lg);

    return PopScope(
      canPop: !isForced,
      child: Dialog(
        key: const ValueKey('app_update_dialog'),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        insetPadding: EdgeInsets.all(t.space.s5),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: RepaintBoundary(
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.bgElevated,
                    borderRadius: radius,
                    border: Border.all(color: c.borderDefault),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Padding(
                      padding: EdgeInsets.all(t.space.s5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  release != null
                                      ? '发现新版本 v${release.version}'
                                      : '应用更新',
                                  style: t.text.title2,
                                ),
                              ),
                              if (release != null)
                                _SourceBadge(source: release.source),
                              if (!isForced) ...[
                                SizedBox(width: t.space.s1),
                                IconButton(
                                  key: const ValueKey('update_dialog_close'),
                                  tooltip: '关闭',
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (isForced) ...[
                            SizedBox(height: t.space.s2),
                            Text(
                              '当前版本过旧，请更新到最新版本后继续使用。',
                              style: t.text.footnote.copyWith(
                                color: c.dangerFg,
                              ),
                            ),
                          ],
                          if (release != null &&
                              release.releaseNotes.trim().isNotEmpty) ...[
                            SizedBox(height: t.space.s3),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 180),
                              child: Container(
                                padding: EdgeInsets.all(t.space.s3),
                                decoration: BoxDecoration(
                                  color: c.bgSubtle,
                                  borderRadius: BorderRadius.circular(
                                    t.radius.sm,
                                  ),
                                  border: Border.all(color: c.borderHairline),
                                ),
                                child: SingleChildScrollView(
                                  child: Text(
                                    release.releaseNotes.trim(),
                                    style: t.text.callout.copyWith(
                                      color: c.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          SizedBox(height: t.space.s4),
                          _buildStateBody(context, state, isForced),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStateBody(
    BuildContext context,
    AppUpdateState state,
    bool isForced,
  ) {
    final t = context.tokens;
    final c = t.colors;
    final updater = ref.read(multiSourceUpdaterProvider);

    return switch (state) {
      AppUpdateStateAvailable(:final release) => _buildAvailableActions(
        context,
        release,
        isForced: isForced,
      ),
      AppUpdateDownloading(
        :final source,
        :final receivedBytes,
        :final totalBytes,
        :final progress,
      ) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '正在从 ${updateSourceLabel(source)} 下载…',
                    style: t.text.footnote.copyWith(color: c.textSecondary),
                  ),
                ),
                Text(
                  totalBytes != null && totalBytes > 0
                      ? '${formatBytes(receivedBytes)} / ${formatBytes(totalBytes)}'
                      : formatBytes(receivedBytes),
                  style: t.text.footnote.tabular.copyWith(
                    color: c.textTertiary,
                  ),
                ),
              ],
            ),
            SizedBox(height: t.space.s2),
            ClipRRect(
              borderRadius: BorderRadius.circular(t.radius.full),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: c.vpnTrack,
                valueColor: AlwaysStoppedAnimation<Color>(c.accent),
              ),
            ),
            SizedBox(height: t.space.s4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppButton(
                  key: const ValueKey('update_cancel_download_btn'),
                  label: '取消下载',
                  variant: AppButtonVariant.text,
                  onPressed: updater.cancelDownload,
                ),
              ],
            ),
          ],
        ),
      AppUpdateVerifying() => Row(
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
          ),
          SizedBox(width: t.space.s3),
          Expanded(
            child: Text(
              '正在校验 SHA-256 安装包完整性…',
              style: t.text.callout.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
      AppUpdateReadyToInstall(:final filePath) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.verified_outlined, size: 16, color: c.okFg),
              SizedBox(width: t.space.s2),
              Expanded(
                child: Text(
                  'SHA-256 校验通过，可以打开安装包。',
                  style: t.text.callout.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
          SizedBox(height: t.space.s4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: t.space.s2,
            runSpacing: t.space.s2,
            children: [
              AppButton(
                key: const ValueKey('update_quit_install_btn'),
                label: '退出并安装',
                variant: AppButtonVariant.tinted,
                onPressed: _openingInstaller
                    ? null
                    : () => _quitForInstall(filePath),
              ),
              AppButton.primary(
                key: const ValueKey('update_open_installer_btn'),
                label: '打开安装包（挂载 DMG）',
                loading: _openingInstaller,
                onPressed: _openingInstaller
                    ? null
                    : () => _openInstaller(filePath),
              ),
            ],
          ),
        ],
      ),
      AppUpdateError(:final message, :final release) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message.isEmpty ? '更新过程发生错误，请稍后重试。' : message,
            style: t.text.callout.copyWith(color: c.dangerFg),
          ),
          SizedBox(height: t.space.s4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!isForced)
                AppButton(
                  label: '关闭',
                  variant: AppButtonVariant.text,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              SizedBox(width: t.space.s2),
              AppButton.primary(
                key: const ValueKey('update_retry_btn'),
                label: '重试',
                onPressed: () {
                  if (release != null &&
                      _isMacOS(context) &&
                      release.hasDownloadableArtifact) {
                    updater.downloadUpdate(release);
                  } else {
                    updater.checkAppUpdate(force: true);
                  }
                },
              ),
            ],
          ),
        ],
      ),
      AppUpdateChecking() => Row(
        children: [
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: c.accent),
          ),
          SizedBox(width: t.space.s3),
          Text(
            '正在检查更新…',
            style: t.text.callout.copyWith(color: c.textSecondary),
          ),
        ],
      ),
      AppUpdateStateUpToDate(:final currentVersion, :final source) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '当前版本 v$currentVersion 已是最新（${updateSourceLabel(source)}）。',
            style: t.text.callout.copyWith(color: c.textSecondary),
          ),
          SizedBox(height: t.space.s4),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton.primary(
              label: '知道了',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
      AppUpdateIdle() => Align(
        alignment: Alignment.centerRight,
        child: AppButton(
          label: '关闭',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    };
  }

  Widget _buildAvailableActions(
    BuildContext context,
    AppUpdateRelease release, {
    required bool isForced,
  }) {
    final t = context.tokens;
    final updater = ref.read(multiSourceUpdaterProvider);
    final canDownload = _isMacOS(context) && release.hasDownloadableArtifact;
    final externalUrl = _externalUrlFor(context, release);

    final actions = Wrap(
      alignment: WrapAlignment.end,
      spacing: t.space.s2,
      runSpacing: t.space.s2,
      children: [
        if (!isForced)
          AppButton(
            key: const ValueKey('update_dismiss_version_btn'),
            label: '忽略此版本',
            variant: AppButtonVariant.text,
            loading: _dismissing,
            onPressed: _dismissing ? null : () => _dismiss(release),
          ),
        if (canDownload && externalUrl != null)
          AppButton(
            key: const ValueKey('update_external_link_btn'),
            label: '发布页',
            variant: AppButtonVariant.tinted,
            onPressed: () => _openExternal(release),
          ),
        if (canDownload)
          AppButton.primary(
            key: const ValueKey('update_download_btn'),
            label: '立即下载更新',
            onPressed: () => updater.downloadUpdate(release),
          )
        else if (externalUrl != null)
          AppButton.primary(
            key: const ValueKey('update_open_external_btn'),
            label: switch (externalUrl.host) {
              'testflight.apple.com' => '前往 TestFlight 更新',
              'apps.apple.com' => '前往 App Store 更新',
              _ => '前往发布页下载',
            },
            onPressed: () => _openExternal(release),
          ),
      ],
    );
    if (canDownload || externalUrl != null) return actions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _isMacOS(context)
              ? '这个版本暂时没有适用于这台 Mac 的安装包，请稍后再检查。'
              : '这个版本还没有提供更新链接，请稍后在 TestFlight 或 App Store 中查看。',
          key: const ValueKey('update_no_link_hint'),
          style: t.text.callout.copyWith(color: t.colors.textSecondary),
        ),
        SizedBox(height: t.space.s3),
        actions,
      ],
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.source});

  final UpdateSource source;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.borderHairline),
      ),
      child: Text(
        updateSourceLabel(source),
        style: t.text.caption.copyWith(
          color: c.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
