import '../../data/repositories/sync_auth_exception.dart';
import '../../shared/widgets/app_banner.dart';

/// Fallback copy when [SyncError.message] is empty or whitespace-only.
const defaultSyncErrorMessage = '同步失败，请稍后重试';

/// Returns trimmed [message] when non-empty, otherwise [defaultSyncErrorMessage].
String resolveSyncErrorMessage(String? message) {
  final trimmed = message?.trim() ?? '';
  return trimmed.isEmpty ? defaultSyncErrorMessage : trimmed;
}

/// User-facing Chinese presentation for a [SyncAuthException].
class SyncAuthErrorPresentation {
  const SyncAuthErrorPresentation({
    required this.message,
    required this.tone,
    this.retryable = false,
  });

  final String message;
  final BannerTone tone;
  final bool retryable;
}

/// Maps [SyncAuthException] to localized Chinese copy (docs/architecture.md
/// §16.12). Raw exception strings are never exposed to the UI.
SyncAuthErrorPresentation describeSyncAuthError(SyncAuthException error) =>
    switch (error.kind) {
      SyncAuthErrorKind.invalidEmail => const SyncAuthErrorPresentation(
        message: '请输入有效的邮箱地址',
        tone: BannerTone.danger,
      ),
      SyncAuthErrorKind.invalidOrExpiredOtp => const SyncAuthErrorPresentation(
        message: '验证码不正确或已过期，请核对后重试或重新发送。',
        tone: BannerTone.danger,
      ),
      SyncAuthErrorKind.rateLimited => SyncAuthErrorPresentation(
        message: error.retryAfter != null && error.retryAfter!.inSeconds > 0
            ? '发送过于频繁，请 ${error.retryAfter!.inSeconds} 秒后再试。'
            : '发送过于频繁，请稍后再试。',
        tone: BannerTone.warning,
      ),
      SyncAuthErrorKind.network => const SyncAuthErrorPresentation(
        message: '网络连接失败，请检查网络后重试。',
        tone: BannerTone.danger,
        retryable: true,
      ),
      SyncAuthErrorKind.cloudUnavailable => const SyncAuthErrorPresentation(
        message: '云端服务暂时不可用，请稍后再试。本机记录不受影响。',
        tone: BannerTone.warning,
        retryable: true,
      ),
      SyncAuthErrorKind.notConfigured => const SyncAuthErrorPresentation(
        message: '未配置云同步服务，当前仅在本机使用。',
        tone: BannerTone.neutral,
      ),
      SyncAuthErrorKind.unknown => const SyncAuthErrorPresentation(
        message: '操作未能完成，请稍后重试。',
        tone: BannerTone.danger,
        retryable: true,
      ),
    };
