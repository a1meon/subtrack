import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../domain/entities/platform_category.dart';
import '../../../domain/entities/read_channel.dart';
import '../../../shared/quota_format.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/grouped_section.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../../shared/widgets/spring_segmented_control.dart';
import '../../../shared/widgets/tactile_scale.dart';
import '../../accounts/accounts_controller.dart';
import '../../home/home_category_filter.dart';
import '../panel_address.dart';
import 'field_row.dart';

/// Step 1 of adding (V2): search, 5-category spring filter rail, monochrome
/// preset platform grid with tactile press feedback, and custom platform entry
/// with V2 category + optional direct read channel selection.
class PlatformPicker extends ConsumerStatefulWidget {
  const PlatformPicker({super.key, required this.onPicked});

  final ValueChanged<Platform> onPicked;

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
  bool _adding = false;
  String? _customError;
  String? _panelError;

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
  /// the custom form, where the user enters their panel's.
  void _pick(Platform p) {
    if (p.readChannel != ReadChannel.tplV2board || p.homepageUrl != null) {
      widget.onPicked(p);
      return;
    }
    _setChannel(ReadChannel.tplV2board);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _panelFocus.requestFocus();
    });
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
    final t = context.tokens;
    final platforms = ref.watch(platformsProvider);
    final all = platforms.value;
    if (all == null) {
      return platforms.hasError
          ? const EmptyState(icon: Icons.cloud_off_rounded, title: '加载失败')
          : const Center(child: CircularProgressIndicator());
    }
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
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: '搜索平台',
            prefixIcon: Icon(Icons.search_rounded, size: 18),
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
        SizedBox(height: t.space.s4),
        if (list.isNotEmpty)
          LayoutBuilder(
            builder: (context, c) {
              final cols = (c.maxWidth / 160).floor().clamp(2, 3);
              final w = (c.maxWidth - t.space.s3 * (cols - 1)) / cols;
              return Wrap(
                spacing: t.space.s3,
                runSpacing: t.space.s3,
                children: [
                  for (final p in list)
                    SizedBox(
                      width: w,
                      child: _Tile(platform: p, onTap: () => _pick(p)),
                    ),
                ],
              );
            },
          )
        else
          Padding(
            padding: EdgeInsets.symmetric(vertical: t.space.s4),
            child: Text(
              q.isNotEmpty
                  ? '没有找到「${_search.text.trim()}」，可以在下方自定义'
                  : '当前分类暂无预置平台，可在下方自定义添加',
              textAlign: TextAlign.center,
              style: t.text.callout.copyWith(color: t.colors.textSecondary),
            ),
          ),
        SizedBox(height: t.space.s6),
        Text(
          '自定义平台',
          style: t.text.footnote.copyWith(color: t.colors.textSecondary),
        ),
        SizedBox(height: t.space.s2),
        AppCard(
          child: Column(
            children: [
              FieldRow(
                label: '名称',
                controller: _custom,
                hint: '如 自建机场 / Midjourney',
                error: _customError,
                onEditingComplete: () => _addCustom(all),
              ),
              const Divider(),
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
              const Divider(),
              PopupMenuButton<String>(
                key: const ValueKey('custom_platform_channel_picker'),
                tooltip: '读取方式',
                initialValue: _customChannel?.wireValue ?? '__manual__',
                onSelected: (val) => _setChannel(
                  val == '__manual__' ? null : ReadChannel.fromWire(val),
                ),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: '__manual__',
                    child: Text('仅手动记录'),
                  ),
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
              if (_isPanel) ...[
                const Divider(),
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
            ],
          ),
        ),
        if (_isPanel) ...[
          SizedBox(height: t.space.s2),
          Text(
            '填写机场官网的网址，不要填订阅链接。网址会随平台同步，登录信息只存本机。',
            style: t.text.footnote.copyWith(color: t.colors.textSecondary),
          ),
        ],
        SizedBox(height: t.space.s3),
        AppButton(
          label: '使用这个平台',
          variant: AppButtonVariant.tinted,
          loading: _adding,
          onPressed: () => _addCustom(all),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.platform, required this.onTap});

  final Platform platform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    final isDirect = supportsDirectSecret(platform);
    final isAuto = platform.supportsWebReader || isDirect;
    final statusLabel = isDirect
        ? '直连读取'
        : (platform.supportsWebReader ? '自动读取' : '手动');
    return Semantics(
      button: true,
      label: isAuto ? '${platform.name}，可$statusLabel' : platform.name,
      excludeSemantics: true,
      child: TactileScale(
        child: AppCard(
          onTap: onTap,
          radius: 12,
          padding: EdgeInsets.all(t.space.s3),
          child: Row(
            children: [
              PlatformAvatar(platform: platform, size: 28),
              SizedBox(width: t.space.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      platform.name,
                      style: t.text.headline,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isAuto) ...[
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: c.okFg,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            statusLabel,
                            style: t.text.caption.copyWith(
                              fontSize: 11,
                              color: isAuto ? c.textSecondary : c.textTertiary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
