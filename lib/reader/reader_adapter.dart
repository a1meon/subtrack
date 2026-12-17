import '../domain/entities/account.dart';
import '../domain/entities/login_spec.dart';
import '../domain/entities/read_result.dart';

/// Per-platform reader (docs/architecture.md §6). The default
/// implementation is the rule-driven `RuleBasedReaderAdapter`.
abstract interface class ReaderAdapter {
  String get platformId;

  /// 登录页所需参数（来自规则）；登录页 UI 由前端渲染，见 §13 ReaderService.prepareLogin
  LoginSpec loginSpec(Account account);

  /// 无界面（或隐藏 WebView）执行读取；不修改数据库，只返回结果
  Future<ReadResult> read(Account account);

  /// 清除该账号的本机登录态
  Future<void> logout(Account account);
}
