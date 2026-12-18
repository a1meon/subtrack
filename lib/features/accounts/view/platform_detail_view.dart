import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/account.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/subscription_view.dart';
import '../../../shared/format.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/adaptive.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/local_only_badge.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../home/home_controller.dart';
import '../../home/home_sections.dart';
import '../accounts_controller.dart';
import 'account_card.dart';
import 'add_account_card.dart';

/// Platform + multi-account detail body (docs/design/04 §2). Used as a
/// pushed page on phones and as the detail pane on Mac ([embedded]).
class PlatformDetailView extends ConsumerStatefulWidget {
  const PlatformDetailView({
    super.key,
    required this.platformId,
    this.highlightAccountId,
    this.embedded = false,
  });

  final String platformId;

  /// Scrolled into view and outlined.
  final String? highlightAccountId;
  final bool embedded;

  @override
  ConsumerState<PlatformDetailView> createState() => _PlatformDetailViewState();
}

class _PlatformDetailViewState extends ConsumerState<PlatformDetailView> {
  final _highlightKey = GlobalKey();
  final _scrollController = ScrollController();
  String? _scrolledTo;

  @override
  void didUpdateWidget(covariant PlatformDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.platformId != widget.platformId) {
      _scrolledTo = null;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToHighlight(List<Account> ordered) {
    final id = widget.highlightAccountId;
    if (id == null || id == _scrolledTo) return;
    final isFirst = ordered.isNotEmpty && ordered.first.id == id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (isFirst) {
        _scrolledTo = id;
        // Keep the 64px platform avatar & header visible at the top instead
        // of pushing the first account card to 20% of the viewport.
        if (_scrollController.hasClients && _scrollController.offset > 0) {
          if (reduceMotionOf(context)) {
            _scrollController.jumpTo(0);
          } else {
            _scrollController.animateTo(
              0,
              duration: context.tokens.motion.base,
              curve: Curves.easeOut,
            );
          }
        }
        return;
      }
      final ctx = _highlightKey.currentContext;
      if (ctx == null) return;
      _scrolledTo = id;
      if (_isFullyVisible(ctx)) return;
      Scrollable.ensureVisible(
        ctx,
        duration: reduceMotionOf(context)
            ? Duration.zero
            : context.tokens.motion.base,
        alignment: 0.2,
      );
    });
  }

  bool _isFullyVisible(BuildContext ctx) {
    final target = ctx.findRenderObject();
    final scrollable = Scrollable.maybeOf(ctx);
    if (target is! RenderBox || !target.hasSize || scrollable == null) {
      return false;
    }
    final viewport = scrollable.context.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return false;
    final topLeft = target.localToGlobal(Offset.zero, ancestor: viewport);
    final bottomRight = target.localToGlobal(
      target.size.bottomRight(Offset.zero),
      ancestor: viewport,
    );
    return topLeft.dy >= 0 && bottomRight.dy <= viewport.size.height;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final platforms = ref.watch(platformsProvider);
    final accounts = ref.watch(platformAccountsProvider(widget.platformId));
    final views = ref.watch(homeSubscriptionsProvider);
    if (platforms.hasError || accounts.hasError || views.hasError) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: '加载失败',
        action: AppButton.primary(
          label: '重试',
          onPressed: () {
            ref.invalidate(platformsProvider);
            ref.invalidate(platformAccountsProvider(widget.platformId));
            ref.invalidate(homeSubscriptionsProvider);
          },
        ),
      );
    }
    final p = platforms.value;
    final a = accounts.value;
    final v = views.value;
    if (p == null || a == null || v == null) {
      return Padding(
        padding: EdgeInsets.all(t.space.s4),
        child: const SkeletonList(rows: 2, showSummary: false),
      );
    }
    final platform = p.where((x) => x.id == widget.platformId).firstOrNull;
    if (platform == null) {
      return const EmptyState(
        icon: Icons.search_off_rounded,
        title: '找不到这个平台',
        message: '它可能已被删除。',
      );
    }
    final mine = v.where((x) => x.platform.id == platform.id).toList()
      ..sort(compareForList);
    final ordered = _orderAccounts(a, mine);
    _scrollToHighlight(ordered);
    final pad = t.isDesktop ? 28.0 : t.space.s4;
    return SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(
        pad,
        widget.embedded ? pad : t.space.s2,
        pad,
        pad,
      ),
      child: ContentWidth(
        maxWidth: t.isDesktop ? 640 : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              platform: platform,
              accounts: a.length,
              views: mine,
              horizontal: widget.embedded,
              onAddAccount: () => triggerAddAccount(context, platform),
            ),
            const Divider(),
            for (var i = 0; i < ordered.length; i++) ...[
              if (i > 0) const Divider(),
              AccountCard(
                key: ordered[i].id == widget.highlightAccountId
                    ? _highlightKey
                    : ValueKey(ordered[i].id),
                platform: platform,
                account: ordered[i],
                siblings: a,
                subscriptions: [
                  for (final x in mine)
                    if (x.account.id == ordered[i].id) x,
                ],
                highlighted: ordered[i].id == widget.highlightAccountId,
                flashHighlight: !widget.embedded,
              ),
            ],
            if (platform.supportsWebReader) ...[
              SizedBox(height: t.space.s4),
              const LocalOnlyBadge(suffix: '可登录后自动读取套餐和到期日'),
            ] else if (supportsDirectSecret(platform)) ...[
              SizedBox(height: t.space.s4),
              const LocalOnlyBadge(suffix: '可配置直连凭据自动读取余量，仅存本机钥匙串'),
            ],
          ],
        ),
      ),
    );
  }

  /// Accounts by their nearest due date; accounts without subscriptions last.
  static List<Account> _orderAccounts(
    List<Account> accounts,
    List<SubscriptionView> views,
  ) {
    int rank(Account a) {
      final i = views.indexWhere((v) => v.account.id == a.id);
      return i < 0 ? 1 << 30 : i;
    }

    return [...accounts]..sort((x, y) => rank(x).compareTo(rank(y)));
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.platform,
    required this.accounts,
    required this.views,
    required this.horizontal,
    required this.onAddAccount,
  });

  final Platform platform;
  final int accounts;
  final List<SubscriptionView> views;
  final bool horizontal;
  final VoidCallback onAddAccount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final monthly = sumMonthlyByCurrency(views).map(formatMoney).join(' + ');
    final subtitle = [
      '$accounts 个账号',
      if (monthly.isNotEmpty) '每月 $monthly',
    ].join(' · ');
    final name = Semantics(
      header: true,
      child: Text(
        platform.name,
        style: t.isDesktop ? t.text.largeTitle : t.text.title1,
      ),
    );
    final sub = Text(
      subtitle,
      style: t.text.subhead.tabular.copyWith(
        fontSize: t.isDesktop ? 12.5 : 13,
        color: c.textSecondary,
      ),
    );
    final addButton = Semantics(
      button: true,
      label: '添加 ${platform.name} 账号',
      excludeSemantics: true,
      child: TactileScale(
        child: Material(
          color: c.bgSubtle,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onAddAccount,
            hoverColor: c.bgHover,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 14, color: c.textPrimary),
                    const SizedBox(width: 4),
                    Text(
                      '添加账号',
                      style: t.text.footnote.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: c.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: t.space.s5),
      child: Row(
        children: [
          PlatformAvatar(platform: platform, size: 48),
          SizedBox(width: t.space.s3 + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, const SizedBox(height: 2), sub],
            ),
          ),
          SizedBox(width: t.space.s2),
          addButton,
        ],
      ),
    );
  }
}
