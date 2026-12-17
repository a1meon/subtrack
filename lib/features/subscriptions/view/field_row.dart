import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_tokens.dart';

/// Inline text input inside a grouped form card: label left, borderless
/// field right-aligned. [error] renders below with an icon (02 §7: never
/// colour alone).
class FieldRow extends StatelessWidget {
  const FieldRow({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.error,
    this.keyboardType,
    this.onChanged,
    this.prefix,
    this.textAlign = TextAlign.end,
    this.maxLines = 1,
    this.autofocus = false,
    this.focusNode,
    this.onEditingComplete,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? error;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  /// Widget before the field (currency button).
  final Widget? prefix;
  final TextAlign textAlign;
  final int maxLines;
  final bool autofocus;
  final FocusNode? focusNode;
  final VoidCallback? onEditingComplete;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textAlign: textAlign,
      maxLines: maxLines,
      minLines: 1,
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      style: t.text.body,
      decoration: InputDecoration(
        hintText: hint,
        filled: false,
        isCollapsed: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: t.space.s2),
      ),
    );
    return Semantics(
      textField: true,
      label: label,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: t.formRowHeight),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: t.space.s4,
            vertical: t.space.s1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: maxLines > 1
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  if (maxLines == 1) ...[
                    ExcludeSemantics(child: Text(label, style: t.text.body)),
                    SizedBox(width: t.space.s3),
                  ],
                  ?prefix,
                  Expanded(child: field),
                ],
              ),
              if (error != null) FieldError(error!),
            ],
          ),
        ),
      ),
    );
  }
}

/// Error line: icon + `footnote` in `danger.fg`.
class FieldError extends StatelessWidget {
  const FieldError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: t.space.s2),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 14,
              color: t.colors.dangerFg,
            ),
            SizedBox(width: t.space.s1),
            Expanded(
              child: Text(
                message,
                style: t.text.footnote.copyWith(color: t.colors.dangerFg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
