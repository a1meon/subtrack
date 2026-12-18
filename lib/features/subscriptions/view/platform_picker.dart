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
import '../../../shared/widgets/platform_icon_picker.dart';
import '../../../shared/widgets/platform_icons.dart';
import '../../../shared/widgets/spring_segmented_control.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../accounts/accounts_controller.dart';
import '../../home/home_category_filter.dart';
import '../panel_address.dart';
import 'field_row.dart';

/// Display section titles for grouped "全部" view in [PlatformPicker].
String _sectionTitleFor(PlatformCategory category) => switch (category) {
  PlatformCategory.aiTools => 'AI 工具',
  PlatformCategory.video => '视频娱乐',
  PlatformCategory.music => '音乐播客',
  PlatformCategory.vpn => 'VPN 与网络',
  PlatformCategory.other => '效率与会员',
};

const List<PlatformCategory> _sectionOrder = [
  PlatformCategory.aiTools,
  PlatformCategory.video,
  PlatformCategory.music,
  PlatformCategory.vpn,
  PlatformCategory.other,
];

/// Step 1 of adding (V2.2):
/// - Search bar + standalone `+ 自定义` entry on top (never mixed into built-in rows).
/// - Under `全部`, platforms are grouped cleanly by category with authentic
///   vector icons and zero cluttered capability badges.
/// - Custom sub-view includes live 64-icon + 10-color Icon Picker.
class PlatformPicker extends ConsumerStatefulWidget {
  const PlatformPicker({
    super.key,
    required this.onPicked,
    this.creatingCustom,
    this.onCreatingCustomChanged,
  });

  final ValueChanged<Platform> onPicked;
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
  String? _customIconEmoji;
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

  void _pick(Platform p) {
    if (p.readChannel != ReadChannel.tplV2board || p.homepageUrl != null) {
      widget.onPicked(p);
      return;
    }
    setState(() {
      _customChannel = ReadChannel.tplV2board;
      _customCategory = PlatformCategory.vpn;
      _customIconEmoji ??= encodePlatformIcon('net_plane', swatchId: 'indigo');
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

  Future<void> _pickCustomIcon() async {
    final picked = await showPlatformIconPicker(
      context,
      initialEncoded: _customIconEmoji,
    );
    if (picked != null && mounted) {
      setState(() => _customIconEmoji = picked);
    }
  }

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
            iconEmoji: _customIconEmoji,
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
    final filtered = [
      for (final p in searched)
        if (_category.matchesPlatformCategory(p.category)) p,
    ];

    int countFor(UiCategoryFilter cat) => cat == UiCategoryFilter.all
        ? searched.length
        : searched.where((p) => cat.matchesPlatformCategory(p.category)).length;

    final showGrouped = _category == UiCategoryFilter.all && q.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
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
            ),
            SizedBox(width: t.space.s2),
            Semantics(
              button: true,
              label: '自定义订阅',
              excludeSemantics: true,
              child: TactileScale(
                child: Material(
                  key: const ValueKey('add_custom_platform_entry'),
                  color: c.bgSubtle,
                  borderRadius: BorderRadius.circular(10),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _openCustomSubView(prefillName: _search.text),
                    hoverColor: c.bgHover,
                    child: SizedBox(
                      height: t.isDesktop ? 34 : 38,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 15,
                              color: c.textPrimary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '自定义',
                              style: t.text.subhead.copyWith(
                                fontSize: 13,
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
            ),
          ],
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
        SizedBox(height: t.space.s3),
        if (filtered.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: t.space.s6),
            child: Column(
              children: [
                Text(
                  q.isNotEmpty ? '没有找到「${_search.text.trim()}」' : '暂无平台',
                  textAlign: TextAlign.center,
                  style: t.text.callout.copyWith(color: c.textSecondary),
                ),
                if (q.isNotEmpty) ...[
                  SizedBox(height: t.space.s3),
                  AppButton.primary(
                    label: '创建「${_search.text.trim()}」',
                    icon: Icons.add_rounded,
                    onPressed: () =>
                        _openCustomSubView(prefillName: _search.text),
                  ),
                ],
              ],
            ),
          )
        else if (showGrouped)
          ..._buildGroupedSections(context, filtered, isNarrow: isNarrow)
        else
          _buildPlatformCollection(filtered, isNarrow: isNarrow),
      ],
    );
  }

  List<Widget> _buildGroupedSections(
    BuildContext context,
    List<Platform> all, {
    required bool isNarrow,
  }) {
    final t = context.tokens;
    final c = t.colors;
    final custom = [
      for (final p in all)
        if (p.isCustom) p,
    ];
    final builtIns = [
      for (final p in all)
        if (!p.isCustom) p,
    ];
    final widgets = <Widget>[];

    void addGroup(String title, List<Platform> items) {
      if (items.isEmpty) return;
      if (widgets.isNotEmpty) {
        widgets.add(SizedBox(height: t.space.s4));
      }
      widgets.add(
        Padding(
          padding: EdgeInsets.only(bottom: isNarrow ? t.space.s1 : t.space.s2),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: t.text.footnote.copyWith(
                color: c.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
      widgets.add(_buildPlatformCollection(items, isNarrow: isNarrow));
    }

    for (final cat in _sectionOrder) {
      addGroup(_sectionTitleFor(cat), [
        for (final p in builtIns)
          if (p.category == cat) p,
      ]);
    }
    addGroup('自定义平台', custom);
    return widgets;
  }

  Widget _buildPlatformCollection(
    List<Platform> list, {
    required bool isNarrow,
  }) {
    if (isNarrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 44),
                child: Divider(),
              ),
            _MobilePlatformRow(platform: list[i], onTap: () => _pick(list[i])),
          ],
        ],
      );
    }
    return LayoutBuilder(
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
                child: _DesktopPlatformTile(platform: p, onTap: () => _pick(p)),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCustomSubView(BuildContext context, List<Platform> all) {
    final t = context.tokens;
    final c = t.colors;
    final managedByParent = widget.onCreatingCustomChanged != null;
    final previewName = _custom.text.trim().isEmpty ? '?' : _custom.text.trim();
    final previewPlatform = Platform(
      id: '__custom_preview__',
      name: previewName,
      monogram: String.fromCharCode(previewName.runes.first).toUpperCase(),
      colorLight: '#4F46E5',
      colorDark: '#8B8CF8',
      iconEmoji: _customIconEmoji,
      category: _customCategory,
      isCustom: true,
    );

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
        Row(
          children: [
            Semantics(
              button: true,
              label: '选择图标',
              child: TactileScale(
                child: GestureDetector(
                  key: const ValueKey('custom_platform_icon_picker_button'),
                  onTap: _pickCustomIcon,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PlatformAvatar(platform: previewPlatform, size: 48),
                      Positioned(
                        right: -4,
                        bottom: -4,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: c.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.bgCanvas, width: 1.5),
                          ),
                          child: Icon(
                            Icons.edit_rounded,
                            size: 10,
                            color: c.textOnAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(width: t.space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('添加自定义订阅', style: t.text.title2),
                  const SizedBox(height: 2),
                  GestureDetector(
                    onTap: _pickCustomIcon,
                    child: Text(
                      '点击图标更换样式',
                      style: t.text.footnote.copyWith(color: c.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: t.space.s4),
        GroupedSection(
          children: [
            FieldRow(
              label: '名称',
              controller: _custom,
              hint: '如 自建机场 / 服务名',
              error: _customError,
              onChanged: (_) => setState(() {}),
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

class _MobilePlatformRow extends StatelessWidget {
  const _MobilePlatformRow({required this.platform, required this.onTap});

  final Platform platform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Semantics(
      button: true,
      label: platform.name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(t.radius.xs),
        hoverColor: c.bgHover,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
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
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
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

class _DesktopPlatformTile extends StatelessWidget {
  const _DesktopPlatformTile({required this.platform, required this.onTap});

  final Platform platform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    return Semantics(
      button: true,
      label: platform.name,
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  PlatformAvatar(platform: platform, size: 26),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      platform.name,
                      style: t.text.headline.copyWith(fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
