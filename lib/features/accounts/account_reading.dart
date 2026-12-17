import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/field_conflict.dart';
import '../../domain/entities/login_result.dart';
import '../../domain/entities/platform.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/value_objects/local_date.dart';
import '../../shared/format.dart';
import '../../shared/widgets/toast.dart';

// Account-card read actions via the §13 ReaderService. The full login /
// confirmation flow is F5 (features/reader); until then the card calls the
// service directly and reports outcomes with toasts.

/// "立即读取": refresh, then apply the snapshot. Returns conflicts the user
/// must resolve (manually edited fields that differ from the read value).
Future<List<FieldConflict>> readAccount(
  BuildContext context,
  WidgetRef ref,
  Platform platform,
  Account account,
) async {
  final reader = ref.read(readerServiceProvider);
  final ReadResult result;
  try {
    result = await reader.refresh(account.id);
  } on Object catch (_) {
    if (context.mounted) showToast(context, '连接超时，请检查网络');
    return const [];
  }
  if (!context.mounted) return const [];
  switch (result) {
    case ReadOk(:final snapshot):
      final conflicts = await reader.applySnapshot(account.id, snapshot);
      if (context.mounted) {
        showToast(
          context,
          conflicts.isEmpty ? '已更新 ${account.label}' : '读取结果与你填写的不同，请确认',
        );
      }
      return conflicts;
    case ReadNeedsLogin():
      showToast(context, '${account.label} 需要重新登录');
    case ReadRuleError():
      showToast(context, '${platform.name} 页面有变化，暂时无法自动读取。可以手动填写。');
    case ReadUnsupported():
      showToast(context, '${platform.name} 暂不支持自动读取，可以手动填写');
  }
  return const [];
}

/// "连接账号" / "重新登录": opens the login web view, then reads.
Future<List<FieldConflict>> connectAccount(
  BuildContext context,
  WidgetRef ref,
  Platform platform,
  Account account,
) async {
  final LoginResult login;
  try {
    login = await ref.read(readerServiceProvider).openLogin(account.id);
  } on Object catch (_) {
    if (context.mounted) showToast(context, '连接超时，请检查网络');
    return const [];
  }
  if (!context.mounted) return const [];
  switch (login) {
    case LoginResult.loggedIn:
      return readAccount(context, ref, platform, account);
    case LoginResult.cancelled:
      return const [];
    case LoginResult.failed:
      showToast(context, '第三方登录可能无法在这里完成，请改用邮箱和密码登录，或改为手动填写');
      return const [];
  }
}

/// Chinese name of a `manualFields` field.
String fieldName(String field) => switch (field) {
  'planName' => '套餐',
  'nextDueDate' => '到期日',
  'priceMinor' => '价格',
  'currency' => '币种',
  'autoRenew' => '自动续费',
  _ => field,
};

/// Display value of a conflict side.
String fieldValue(Object? value, LocalDate today) => switch (value) {
  null => '未读取到',
  LocalDate d => formatMonthDay(d, today: today),
  bool b => b ? '开' : '关',
  _ => '$value',
};
