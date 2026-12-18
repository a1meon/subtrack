import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/platform_category.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/spring_segmented_control.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../accounts/accounts_controller.dart';
import '../../home/home_category_filter.dart';
import '../panel_address.dart';
import 'field_row.dart';

/// Step 1 of adding (V2.1 Editorial & Frameless Craft):
/// - Borderless `bgSubtle` search field + frameless underline category rail.
/// - Mobile (`< 600px`): single-column frameless hairline list (52px rows,
///   full platform name without truncation, zero green dots, zero "手动").
/// - Desktop (`>= 600px`): 3-column frameless grid (zero borders/dots/"手动").
/// - Custom platform collapsed into a single `+ 添加自定义订阅…` row at the
///   bottom, transitioning cleanly to a dedicated custom-platform sub-view.
class PlatformPicker extends ConsumerStatefulWidget {
  const PlatformPicker({
    super.key,
    required this.onPicked,
    this.creatingCustom,
    this.onCreatingCustomChanged,
  });

  final ValueChanged<Platform> onPicked;

  /// Optional externally controlled flag for the custom-platform sub-view so
  /// [SubscriptionEditor] can render `‹ 返回` in [EditorTopBar].
  final bool? creatingCustom;
  final ValueChanged<bool>? onCreatingCustomChanged;

  @override
  ConsumerState<PlatformPicker> createState() => _PlatformPickerState();
}

class _PlatformPickerState extends ConsumerState<PlatformPicker> {
  final _search = TextEditingController();
  final _custom = TextEditingController();
  final _panel = TextEditingController();
  final _panelFocus = FocusNode();
  UiCategoryFilter _category = UiCategoryFilter.all;
  PlatformCategory _customCategory = PlatformCategory.other;
  ReadChannel? _customChannel;
  bool _localCreatingCustom = false;
  bool _adding = false;
  String? _customError;
  String? _panelError;

  bool get _creatingCustom => widget.creatingCustom ?? _localCreatingCustom;

  void _setCreatingCustom(bool value) {
    if (widget.onCreatingCustomChanged != null) {
      widget.onCreatingCustomChanged!(value);
    }
    if (widget.creatingCustom == null) {
      setState(() => _localCreatingCustom = value);
    }
  }

  bool get _isPanel => _customChannel == ReadChannel.tplV2board;

  @override
  void dispose() {
    _search.dispose();
    _custom.dispose();
    _panel.dispose();
    _panelFocus.dispose();
    super.dispose();
  }

  /// The built-in V2Board entry has no address of its own, so it leads to
  /// the custom sub-view with the panel URL field focused.
  void _pick(Platform p) {
    if (p.readChannel != ReadChannel.tplV2board || p.homepageUrl != null) {
      widget.onPicked(p);
      return;
    }
    setState(() {
      _customChannel = ReadChannel.tplV2board;
      _customCategory = PlatformCategory.vpn;
      _panelError = null;
      _customError = null;
    });
    _setCreatingCustom(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _panelFocus.requestFocus();
    });
  }

  void _openCustomSubView({String? prefillName}) {
    final trimmed = prefillName?.trim() ?? '';
    if (trimmed.isNotEmpty && _custom.text.trim().isEmpty) {
      _custom.text = trimmed;
    }
    setState(() {
      _customError = null;
      _panelError = null;
    });
    _setCreatingCustom(true);
  }

  void _setChannel(ReadChannel? channel) => setState(() {
    _customChannel = channel;
    _panelError = null;
    if (_isPanel) _customCategory = PlatformCategory.vpn;
  });

  Future<void> _addCustom(List<Platform> existing) async {
    String? panelUrl;
    if (_isPanel) {
      final panel = checkPanelAddress(_panel.text);
      setState(() => _panelError = panel.error);
      if (panel.error != null) return;
      panelUrl = panel.url;
    }
    final name = _custom.text.trim();
    if (name.isEmpty) {
      setState(() => _customError = '请输入平台名称');
      return;
    }
    final same = existing
        .where((p) => p.name.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    if (same != null) {
      // Picking it would silently drop the address just entered.
      if (_isPanel && same.homepageUrl != panelUrl) {
        setState(() => _customError = '已有同名平台，请换一个名称');
        return;
      }
      widget.onPicked(same);
      return;
    }
    setState(() {
      _adding = true;
      _customError = null;
    });
    try {
      final p = await ref
          .read(platformRepositoryProvider)
          .addCustom(
            name: name,
            homepageUrl: panelUrl,
            category: _customCategory,
            readChannel: _customChannel,
          );
      if (!mounted) return;
      widget.onPicked(p);
    } on Object catch (_) {
      if (mounted) setState(() => _customError = '添加失败，请重试');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotionV2.isReduced(context);
    final platforms = ref.watch(platformsProvider);
    final all = platforms.value;
    if (all == null) {
      return platforms.hasError
          ? const EmptyState(icon: Icons.cloud_off_rounded, title: '加载失败')
          : const Center(child: CircularProgressIndicator());
    }

    final currentKey = ValueKey(_creatingCustom ? 'custom' : 'list');
    final content = _creatingCustom
        ? _buildCustomSubView(context, all)
        : _buildPickerList(context, all);

    return AnimatedSwitcher(
      duration: reduced ? AppMotionV2.reduced : AppMotionV2.step,
      switchInCurve: AppMotionV2.decel,
      switchOutCurve: AppMotionV2.exit,
      transitionBuilder: (child, animation) {
        if (reduced) {
          return FadeTransition(opacity: animation, child: child);
        }
        final isIncoming = child.key == currentKey;
        final dir = _creatingCustom ? 1 : -1;
        final dxStart = isIncoming ? 24.0 * dir : -20.0 * dir;
        return FadeTransition(
          opacity: animation,
          child: AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, cWidget) => Transform.translate(
              offset: Offset((1.0 - animation.value) * dxStart, 0),
              child: cWidget,
            ),
          ),
        );
      },
      child: KeyedSubtree(key: currentKey, child: content),
    );
  }

  Widget _buildPickerList(BuildContext context, List<Platform> all) {
    final t = context.tokens;
    final c = t.colors;
    final isNarrow =
        MediaQuery.sizeOf(context).width < t.layout.breakpointMedium;
    final q = _search.text.trim().toLowerCase();
    final searched = [
      for (final p in all)
        if (q.isEmpty || p.name.toLowerCase().contains(q)) p,
    ];
    final list =
        [
          for (final p in searched)
            if (_category.matchesPlatformCategory(p.category)) p,
        ]..sort((a, b) {
          final aAuto = a.supportsWebReader || supportsDirectSecret(a);
          final bAuto = b.supportsWebReader || supportsDirectSecret(b);
          if (aAuto != bAuto) {
            return aAuto ? -1 : 1;
          }
          return a.name.compareTo(b.name);
        });

    int countFor(UiCategoryFilter cat) => cat == UiCategoryFilter.all
        ? searched.length
        : searched.where((p) => cat.matchesPlatformCategory(p.category)).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: t.isDesktop ? 34 : 38,
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            style: t.text.body,
            decoration: InputDecoration(
              hintText: '搜索平台',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: t.space.s3,
                vertical: t.isDesktop ? 7 : 9,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 16,
                color: c.textTertiary,
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 34),
            ),
          ),
        ),
        SizedBox(height: t.space.s3),
        SlidingCategoryBar<UiCategoryFilter>(
          semanticLabel: '平台分类筛选',
          items: [
            for (final cat in UiCategoryFilter.values)
              SpringSegmentItem<UiCategoryFilter>(
                value: cat,
                label: cat.label,
                count: countFor(cat),
              ),
          ],
          selected: _category,
          onChanged: (next) => setState(() => _category = next),
        ),
        SizedBox(height: isNarrow ? t.space.s1 : t.space.s3),
        if (list.isNotEmpty)
          if (isNarrow)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(start: 44),
                      child: Divider(),
                    ),
                  _MobilePlatformRow(
                    platform: list[i],
                    onTap: () => _pick(list[i]),
                  ),
                ],
              ],
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const cols = 3;
                const gap = 8.0;
                final w = (constraints.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final p in list)
                      SizedBox(
                        width: w,
                        child: _DesktopPlatformTile(
                          platform: p,
                          onTap: () => _pick(p),
                        ),
                      ),
                  ],
                );
              },
            )
        else
          Padding(
            padding: EdgeInsets.symmetric(vertical: t.space.s4),
            child: Text(
              q.isNotEmpty ? '没有找到「${_search.text.trim()}」' : '当前分类暂无预置平台',
              textAlign: TextAlign.center,
              style: t.text.callout.copyWith(color: c.textSecondary),
            ),
          ),
        if (list.isNotEmpty) ...[
          if (!isNarrow) SizedBox(height: t.space.s3),
          const Divider(),
        ],
        _AddCustomEntryRow(
          searchQuery: _search.text.trim(),
          onTap: () => _openCustomSubView(prefillName: _search.text),
        ),
      ],
    );
  }

  Widget _buildCustomSubView(BuildContext context, List<Platform> all) {
    final t = context.tokens;
    final c = t.colors;
    final managedByParent = widget.onCreatingCustomChanged != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!managedByParent) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _setCreatingCustom(false),
              style: TextButton.styleFrom(
                foregroundColor: c.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.chevron_left_rounded, size: 18),
              label: Text(
                '返回平台列表',
                style: t.text.subhead.copyWith(color: c.textSecondary),
              ),
            ),
          ),
          SizedBox(height: t.space.s2),
        ],
        Text('添加自定义订阅', style: t.text.title2),
        SizedBox(height: t.space.s4),
        GroupedSection(
          footer: _isPanel ? '填写机场官网的网址，不要填订阅链接。网址会随平台同步，登录信息只存本机。' : null,
          children: [
            FieldRow(
              label: '名称',
              controller: _custom,
              hint: '如 自建机场 / Midjourney',
              error: _customError,
              onEditingComplete: () => _addCustom(all),
            ),
            PopupMenuButton<PlatformCategory>(
              key: const ValueKey('custom_platform_category_picker'),
              tooltip: '选择分类',
              initialValue: _customCategory,
              onSelected: (cat) => setState(() {
                _customCategory = cat;
                if (cat == PlatformCategory.vpn && _customChannel == null) {
                  _customChannel = ReadChannel.subUrl;
                }
              }),
              itemBuilder: (_) => [
                for (final cat in PlatformCategory.values)
                  PopupMenuItem(
                    value: cat,
                    child: Text(uiCategoryLabelOf(cat)),
                  ),
              ],
              child: IgnorePointer(
                child: FormRow(
                  label: '分类',
                  value: uiCategoryLabelOf(_customCategory),
                  showChevron: true,
                  onTap: () {},
                ),
              ),
            ),
            PopupMenuButton<String>(
              key: const ValueKey('custom_platform_channel_picker'),
              tooltip: '读取方式',
              initialValue: _customChannel?.wireValue ?? '__manual__',
              onSelected: (val) => _setChannel(
                val == '__manual__' ? null : ReadChannel.fromWire(val),
              ),
              itemBuilder: (_) => [
                const PopupMenuItem(value: '__manual__', child: Text('仅手动记录')),
                for (final ch in const [
                  ReadChannel.subUrl,
                  ReadChannel.tplV2board,
                  ReadChannel.apiKey,
                ])
                  PopupMenuItem(
                    value: ch.wireValue,
                    child: Text(readChannelLabel(ch)),
                  ),
              ],
              child: IgnorePointer(
                child: FormRow(
                  label: '读取方式',
                  value: _customChannel == null
                      ? '仅手动记录'
                      : readChannelLabel(_customChannel!),
                  showChevron: true,
                  onTap: () {},
                ),
              ),
            ),
            if (_isPanel)
              FieldRow(
                key: const ValueKey('custom_platform_panel_input'),
                label: '机场网址',
                controller: _panel,
                focusNode: _panelFocus,
                hint: 'https://panel.example.com',
                keyboardType: TextInputType.url,
                error: _panelError,
                onEditingComplete: () => _addCustom(all),
              ),
          ],
        ),
        AppButton.primary(
          key: const ValueKey('custom_platform_submit_button'),
          label: '下一步',
          large: !t.isDesktop,
          expand: true,
          loading: _adding,
          onPressed: () => _addCustom(all),
        ),
      ],
    );
  }
}

String? _capabilityBadgeLabel(Platform platform) {
  if (supportsDirectSecret(platform)) return '直连';
  if (platform.supportsWebReader) return '自动读取';
  return null;
}

class _MobilePlatformRow extends StatelessWidget {
  const _MobilePlatformRow({required this.platform, required this.onTap});

  final Platform platform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final capability = _capabilityBadgeLabel(platform);
    return Semantics(
      button: true,
      label: capability != null
          ? '${platform.name}，$capability'
          : platform.name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(t.radius.xs),
        hoverColor: c.bgHover,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                PlatformAvatar(platform: platform, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    platform.name,
                    style: t.text.headline.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: c.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (capability != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.bgSubtle,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      capability,
                      style: t.text.caption.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: c.textTertiary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopPlatformTile extends StatelessWidget {
  const _DesktopPlatformTile({required this.platform, required this.onTap});

  final Platform platform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final capability = _capabilityBadgeLabel(platform);
    return Semantics(
      button: true,
      label: capability != null
          ? '${platform.name}，$capability'
          : platform.name,
      excludeSemantics: true,
      child: TactileScale(
        child: Material(
          color: c.bgSubtle,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            hoverColor: c.bgHover,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  PlatformAvatar(platform: platform, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          platform.name,
                          style: t.text.headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (capability != null) ...[
                          const SizedBox(height: 1),
                          Text(
                            capability,
                            style: t.text.caption.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: c.textTertiary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddCustomEntryRow extends StatelessWidget {
  const _AddCustomEntryRow({required this.searchQuery, required this.onTap});

  final String searchQuery;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Semantics(
      button: true,
      label: searchQuery.isNotEmpty ? '添加自定义订阅，创建 $searchQuery' : '添加自定义订阅',
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('add_custom_platform_entry'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(t.radius.xs),
        hoverColor: c.bgHover,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.bgSubtle,
                    borderRadius: BorderRadius.circular(t.radius.icon(32)),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('添加自定义订阅…', style: t.text.headline),
                      if (searchQuery.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(
                          '创建「$searchQuery」',
                          style: t.text.footnote.copyWith(
                            color: c.textTertiary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: c.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
