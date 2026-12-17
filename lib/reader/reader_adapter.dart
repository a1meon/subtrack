import '../domain/entities/account.dart';
import '../domain/entities/login_result.dart';
import '../domain/entities/read_result.dart';

/// Per-platform reader (docs/architecture.md §6). The default
/// implementation is the rule-driven `RuleBasedReaderAdapter`.
abstract interface class ReaderAdapter {
  String get platformId;

  /// 打开该账号的登录页（可见 WebView），用户手动登录；返回是否检测到已登录
  Future<LoginResult> login(Account account);

  /// 无界面（或隐藏 WebView）执行读取；不修改数据库，只返回结果
  Future<ReadResult> read(Account account);

  /// 清除该账号的本机登录态
  Future<void> logout(Account account);
}
