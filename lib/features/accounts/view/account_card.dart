import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/field_conflict.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../domain/entities/read_status.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/format.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/connection_chip.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../../subscriptions/subscription_actions.dart';
import '../../subscriptions/view/open_subscription_editor.dart';
import '../account_reading.dart';
import 'account_menu.dart';
import 'account_subscription_line.dart';
import 'conflict_row.dart';
import 'direct_secret_sheet.dart';

/// Account card on the platform detail page (docs/design/02 §5): label,
/// connection chip, ⋯ menu, its subscriptions, privacy footer, actions.
class AccountCard extends ConsumerStatefulWidget {
  const AccountCard({
    super.key,
    required this.platform,
    required this.account,
    required this.subscriptions,
    required this.siblings,
    this.highlighted = false,
    this.flashHighlight = false,
  });

  final Platform platform;
  final Account account;

  /// This account's subscriptions, sorted by due date.
  final List<SubscriptionView> subscriptions;

  /// All accounts on the platform (label uniqueness).
  final List<Account> siblings;

  /// Accent outline (selected on Mac, or deep-linked on phones).
  final bool highlighted;

  /// Phones: the outline fades after 1.5 seconds.
  final bool flashHighlight;

  @override
  ConsumerState<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends ConsumerState<AccountCard> {
  bool _reading = false;
  List<FieldConflict> _conflicts = const [];
  bool _flash = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.flashHighlight) {
      _timer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _flash = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _run(
    Future<List<FieldConflict>> Function(
      BuildContext,
      WidgetRef,
      Platform,
      Account,
    )
    action,
  ) async {
    setState(() => _reading = true);
    final conflicts = await action(
      context,
      ref,
      widget.platform,
      widget.account,
    );
    if (mounted) {
      setState(() {
        _reading = false;
        _conflicts = conflicts;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final a = widget.account;
    final today = ref.watch(clockProvider).today();
    final state = connectionStateFor(a.readStatus, reading: _reading);
    final first = widget.subscriptions.firstOrNull;
    final supportsWeb = widget.platform.supportsWebReader;
    final directChannel = directSecretChannelFor(widget.platform);
    final supportsDirect = directChannel != null;
    final directConfigLabel = directChannel == ReadChannel.subUrl
        ? '配置订阅链接'
        : '配置 API Key';
    final highlighted =
        widget.highlighted && (!widget.flashHighlight || _flash);

    final Widget? primary = switch (state) {
      AccountConnection.reading => const AppButton(
        label: '读取中…',
        variant: AppButtonVariant.tinted,
        loading: true,
        onPressed: null,
      ),
      AccountConnection.connected => AppButton(
        label: supportsDirect ? '刷新余量' : '立即读取',
        variant: AppButtonVariant.tinted,
        onPressed: () => _run(readAccount),
      ),
      AccountConnection.needsLogin when supportsDirect => AppButton.primary(
        label: directConfigLabel,
        onPressed: () => openDirectSecretDialog(
          context,
          platform: widget.platform,
          account: a,
        ),
      ),
      AccountConnection.needsLogin => AppButton.primary(
        label: '重新登录',
        onPressed: () => _run(connectAccount),
      ),
      AccountConnection.failed => AppButton(
        label: '查看原因',
        variant: AppButtonVariant.destructive,
        onPressed: () => _run(readAccount),
      ),
      AccountConnection.manual when supportsDirect => AppButton(
        label: directConfigLabel,
        variant: AppButtonVariant.tinted,
        onPressed: () => openDirectSecretDialog(
          context,
          platform: widget.platform,
          account: a,
        ),
      ),
      AccountConnection.manual when supportsWeb => AppButton(
        label: '连接账号',
        variant: AppButtonVariant.tinted,
        onPressed: () => _run(connectAccount),
      ),
      AccountConnection.manual => null,
    };

    final footer = a.readStatus == ReadStatus.never
        ? Row(
            children: [
              Icon(Icons.edit_outlined, size: 13, color: t.colors.textTertiary),
              SizedBox(width: t.space.s1),
              Expanded(
                child: Text(
                  '手动记录 · 最近修改 ${formatTimestamp(a.localUpdatedAt, today)}',
                  style: t.text.footnote.copyWith(color: t.colors.textTertiary),
                ),
              ),
            ],
          )
        : LocalOnlyBadge(
            suffix: a.lastReadAt == null
                ? '尚未读取'
                : '上次读取 ${formatTimestamp(a.lastReadAt!, today)}',
          );

    return AnimatedContainer(
      duration: t.motion.base,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(t.radius.md + 2),
        border: Border.all(
          color: highlighted ? t.colors.accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: AppCard(
        padding: EdgeInsets.fromLTRB(
          t.isDesktop ? t.space.s5 : t.space.s4,
          t.space.s3,
          t.space.s2,
          t.space.s4,
        ),
        child: Padding(
          padding: EdgeInsets.only(right: t.space.s2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(a.label, style: t.text.headline),
                    ),
                  ),
                  ConnectionChip(state: state),
                  AccountMenuButton(
                    platform: widget.platform,
                    account: a,
                    siblings: widget.siblings,
                  ),
                ],
              ),
              if (widget.subscriptions.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: t.space.s1),
                  child: Text(
                    '还没有订阅',
                    style: t.text.callout.copyWith(
                      color: t.colors.textSecondary,
                    ),
                  ),
                ),
              for (final v in widget.subscriptions)
                AccountSubscriptionLine(
                  view: v,
                  showEdit: widget.subscriptions.length > 1,
                ),
              for (final c in _conflicts)
                ConflictRow(
                  conflict: c,
                  onResolved: () => setState(
                    () => _conflicts = [
                      for (final x in _conflicts)
                        if (x != c) x,
                    ],
                  ),
                ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: t.space.s3),
                child: const Divider(),
              ),
              footer,
              SizedBox(height: t.space.s3),
              Wrap(
                spacing: t.space.s2,
                runSpacing: t.space.s2,
                children: [
                  ?primary,
                  if (first == null)
                    AppButton(
                      label: '添加订阅',
                      icon: Icons.add_rounded,
                      onPressed: () => openSubscriptionEditor(
                        context,
                        platformId: widget.platform.id,
                        accountId: a.id,
                      ),
                    )
                  else if (widget.subscriptions.length == 1) ...[
                    AppButton(
                      label: '编辑',
                      onPressed: () => openSubscriptionEditor(
                        context,
                        subscriptionId: first.subscription.id,
                      ),
                    ),
                    if (!first.subscription.noExpiry)
                      AppButton(
                        label: '续费一期',
                        onPressed: () => renewOnePeriod(context, ref, first),
                      ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
