import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../domain/entities/platform.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/platform_avatar.dart';
import '../../accounts/accounts_controller.dart';
import 'field_row.dart';

/// Step 1 of adding (docs/design/04 §3): search, preset grid (readable
/// platforms first, tagged "可自动读取"), and a custom platform by name.
class PlatformPicker extends ConsumerStatefulWidget {
  const PlatformPicker({super.key, required this.onPicked});

  final ValueChanged<Platform> onPicked;

  @override
  ConsumerState<PlatformPicker> createState() => _PlatformPickerState();
}

class _PlatformPickerState extends ConsumerState<PlatformPicker> {
  final _search = TextEditingController();
  final _custom = TextEditingController();
  bool _adding = false;
  String? _customError;

  @override
  void dispose() {
    _search.dispose();
    _custom.dispose();
    super.dispose();
  }

  Future<void> _addCustom(List<Platform> existing) async {
    final name = _custom.text.trim();
    if (name.isEmpty) {
      setState(() => _customError = '请输入平台名称');
      return;
    }
    final same = existing
        .where((p) => p.name.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    if (same != null) {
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
          .addCustom(name: name);
      widget.onPicked(p);
    } on Object catch (_) {
      setState(() => _customError = '添加失败，请重试');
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
    final list =
        [
          for (final p in all)
            if (q.isEmpty || p.name.toLowerCase().contains(q)) p,
        ]..sort((a, b) {
          if (a.supportsWebReader != b.supportsWebReader) {
            return a.supportsWebReader ? -1 : 1;
          }
          return a.name.compareTo(b.name);
        });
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
        SizedBox(height: t.space.s4),
        LayoutBuilder(
          builder: (context, c) {
            final cols = (c.maxWidth / 160).floor().clamp(2, 4);
            final w = (c.maxWidth - t.space.s3 * (cols - 1)) / cols;
            return Wrap(
              spacing: t.space.s3,
              runSpacing: t.space.s3,
              children: [
                for (final p in list)
                  SizedBox(
                    width: w,
                    child: _Tile(platform: p, onTap: () => widget.onPicked(p)),
                  ),
              ],
            );
          },
        ),
        if (list.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: t.space.s4),
            child: Text(
              '没有找到「${_search.text.trim()}」，可以在下方自定义',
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
          child: FieldRow(
            label: '名称',
            controller: _custom,
            hint: '如 Midjourney',
            error: _customError,
            onEditingComplete: () => _addCustom(all),
          ),
        ),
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
    return Semantics(
      button: true,
      label: platform.supportsWebReader
          ? '${platform.name}，可自动读取'
          : platform.name,
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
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
                  if (platform.supportsWebReader)
                    Text(
                      '可自动读取',
                      style: t.text.caption.copyWith(color: t.colors.accent),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
