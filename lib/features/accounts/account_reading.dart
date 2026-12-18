import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/field_conflict.dart';
import '../../domain/entities/platform.dart';
import '../../domain/entities/read_result.dart';
import '../../domain/entities/read_status.dart';
import '../../domain/value_objects/local_date.dart';
import '../../domain/value_objects/money.dart';
import '../../shared/format.dart';
import '../../shared/quota_format.dart';
import '../../shared/widgets/toast.dart';
import '../reader/open_read_flow.dart';

// Account-card read actions via the §13 ReaderService.「立即读取」reads in
// place and reports with toasts;「连接账号」/「重新登录」open the F5 flow.

/// "立即读取": refresh, then apply the snapshot. Returns conflicts the user
/// must resolve (manually edited fields that differ from the read value).
Future<List<FieldConflict>> readAccount(
  BuildContext context,
  WidgetRef ref,
  Platform platform,
  Account account,
) async {
  final reader = ref.read(readerServiceProvider);
  final directChannel = directSecretChannelFor(platform);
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
      showToast(
        context,
        directChannel == null
            ? '${account.label} 需要重新登录'
            : '${account.label} 的${readChannelLabel(directChannel)}已失效，请重新配置',
      );
    case ReadRuleError():
      showToast(
        context,
        directChannel == null
            ? '${platform.name} 页面有变化，暂时无法自动读取。可以手动填写。'
            : '读取失败，请检查网络，或确认${readChannelLabel(directChannel)}是否正确',
      );
    case ReadNoSubscription():
      showToast(context, '${account.label} 目前没有付费订阅');
    case ReadUnsupported():
      showToast(context, '${platform.name} 暂不支持自动读取，可以手动填写');
  }
  return const [];
}

/// "连接账号" / "重新登录": the read flow (F5, docs/design/04 §4); its
/// confirm page resolves conflicts itself, so nothing is returned.
Future<List<FieldConflict>> connectAccount(
  BuildContext context,
  WidgetRef ref,
  Platform platform,
  Account account,
) async {
  await openReadFlow(
    context,
    platformId: platform.id,
    accountId: account.id,
    relogin: account.readStatus == ReadStatus.needsLogin,
  );
  return const [];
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
  Money m => formatMoney(m),
  LocalDate d => formatMonthDay(d, today: today),
  bool b => b ? '开' : '关',
  _ => '$value',
};
