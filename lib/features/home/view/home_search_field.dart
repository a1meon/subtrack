import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';
import '../home_category_filter.dart';
import '../home_controller.dart';
import '../home_scope.dart';
import '../home_sections.dart';

/// Search over platforms, accounts, plans and notes. Always shows the query
/// that filters the list, wherever the field is currently placed.
class HomeSearchField extends ConsumerStatefulWidget {
  const HomeSearchField({
    super.key,
    this.focusNode,
    this.hintText = '搜索 ⌘F',
    this.autofocus = false,
    this.onClose,
  });

  final FocusNode? focusNode;
  final String hintText;
  final bool autofocus;

  /// Escape on an empty field, or the clear button when there is no text.
  final VoidCallback? onClose;

  @override
  ConsumerState<HomeSearchField> createState() => _HomeSearchFieldState();
}

class _HomeSearchFieldState extends ConsumerState<HomeSearchField> {
  late final _text = TextEditingController(text: ref.read(homeSearchProvider));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _search(String query) {
    ref.read(homeSearchProvider.notifier).set(query);
    if (query.trim().isEmpty) return;
    ref
        .read(homeScopeStateProvider.notifier)
        .set(const HomeScope.filter(HomeFilter.all));
    ref.read(homeCategoryProvider.notifier).set(UiCategoryFilter.all);
    ref.read(selectedSubscriptionProvider.notifier).select(null);
  }

  void _clear() {
    if (_text.text.isEmpty) {
      widget.onClose?.call();
    } else {
      _search('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final c = t.colors;
    ref.listen(homeSearchProvider, (_, query) {
      if (_text.text != query) _text.text = query;
    });
    final query = ref.watch(homeSearchProvider);
    final size = t.isDesktop ? 32.0 : 44.0;
    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: side,
    );
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clear},
      child: SizedBox(
        height: size,
        child: TextField(
          controller: _text,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onChanged: _search,
          textInputAction: TextInputAction.search,
          style: t.text.body,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintMaxLines: 1,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 6,
            ),
            border: border(BorderSide.none),
            enabledBorder: border(BorderSide.none),
            focusedBorder: border(BorderSide(color: c.borderStrong)),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 17,
              color: c.textTertiary,
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 32),
            suffixIcon: query.isEmpty && widget.onClose == null
                ? null
                : IconButton(
                    tooltip: query.isEmpty ? '关闭搜索' : '清除搜索',
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(
                      width: size,
                      height: size,
                    ),
                    onPressed: _clear,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: c.textTertiary,
                    ),
                  ),
            suffixIconConstraints: BoxConstraints.tightFor(
              width: size,
              height: size,
            ),
          ),
        ),
      ),
    );
  }
}
