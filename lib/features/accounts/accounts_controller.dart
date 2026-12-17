import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../app/di.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/platform.dart';

part 'accounts_controller.g.dart';

/// Built-in catalog + custom platforms (§13).
@riverpod
Stream<List<Platform>> platforms(Ref ref) =>
    ref.watch(platformRepositoryProvider).watchAll();

/// Accounts on one platform (§13).
@riverpod
Stream<List<Account>> platformAccounts(Ref ref, String platformId) =>
    ref.watch(accountRepositoryProvider).watchByPlatform(platformId);

/// Account label rules (docs/design/04 §3, §3.2): required, ≤ 60
/// characters, unique within the platform. Returns an error or null.
String? validateAccountLabel(
  String label,
  Iterable<Account> siblings, {
  String? exceptId,
}) {
  final trimmed = label.trim();
  if (trimmed.isEmpty) return '请填写账号备注';
  if (trimmed.characters.length > 60) return '账号备注最多 60 个字';
  final taken = siblings.any((a) => a.id != exceptId && a.label == trimmed);
  return taken ? '这个平台已有同名账号，请换一个备注' : null;
}

extension on String {
  Iterable<int> get characters => runes;
}
