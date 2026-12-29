import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../domain/entities/account_label.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/services/draft_validation.dart';
import '../../../shared/widgets/toast.dart';
import '../../accounts/accounts_controller.dart';
import '../../settings/reminder_controller.dart';
import '../subscription_form_model.dart';

/// Outcome of [saveSubscription].
class SaveResult {
  const SaveResult({this.saved = false, this.errors = const {}});

  final bool saved;
  final Map<FormFieldId, String> errors;
}

/// Validates [m], creates the account if needed, upserts the draft and
/// shows「已保存」. The first subscription added asks for notification
/// permission (§8).
Future<SaveResult> saveSubscription(
  BuildContext context,
  WidgetRef ref,
  SubscriptionFormModel m,
  Platform platform, {
  bool categoryOnly = false,
}) async {
  // Never round-trip unrelated fields through form defaults on a category
  // change. In particular, reader prices may be unknown.
  if (categoryOnly) {
    try {
      await ref
          .read(subscriptionRepositoryProvider)
          .setCategory(m.original!.id, m.categoryOverride!);
      if (context.mounted) showToast(context, '已保存');
      return const SaveResult(saved: true);
    } on Object catch (_) {
      if (context.mounted) showToast(context, '保存失败，请重试');
      return const SaveResult();
    }
  }
  final today = ref.read(clockProvider).today();
  final siblings =
      ref.read(platformAccountsProvider(platform.id)).value ?? const [];
  final errors = m.validate(siblingLabels: siblings.map((a) => a.label));
  if (errors.isNotEmpty) return SaveResult(errors: errors);

  final accounts = ref.read(accountRepositoryProvider);
  final subscriptions = ref.read(subscriptionRepositoryProvider);
  final permission = !m.isEdit
      ? ref.read(notificationPermissionProvider.notifier)
      : null;
  var accountId = m.accountId;
  try {
    if (m.newAccount) {
      final created = await accounts.create(
        platformId: platform.id,
        label: m.newAccountLabel.trim().isEmpty
            ? AccountLabel.next(siblings.map((a) => a.label))
            : m.newAccountLabel.trim(),
      );
      accountId = created.id;
      m
        ..newAccount = false
        ..accountId = created.id;
    }
    final draft = m.toDraft(accountId: accountId!, today: today);
    final problems = validateDraft(draft);
    if (problems.isNotEmpty) {
      return SaveResult(errors: {FormFieldId.draft: problems.join('；')});
    }
    await subscriptions.upsert(draft);
  } on ArgumentError catch (e) {
    if (e.name == 'label') {
      return const SaveResult(
        errors: {FormFieldId.accountLabel: '这个平台已有同名账号，请换一个备注'},
      );
    }
    if (context.mounted) showToast(context, '保存失败，请重试');
    return const SaveResult();
  } on Object catch (_) {
    if (context.mounted) showToast(context, '保存失败，请重试');
    return const SaveResult();
  }
  if (permission != null && context.mounted) {
    await permission.ensureIfNeeded();
  }
  if (context.mounted) showToast(context, '已保存');
  return const SaveResult(saved: true);
}
