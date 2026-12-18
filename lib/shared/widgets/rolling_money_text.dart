import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_motion.dart';
import '../../app/theme/app_text_styles.dart';

/// Per-digit vertical odometer money display (`RollingMoneyText`).
///
/// - Punctuation (`,`, `.`, `-`) remains stationary while numeric digits `0–9`
///   roll vertically inside a [ClipRect] (upward when [numericValue] increases,
///   downward when it decreases).
/// - Each digit rolls over `420ms` (`AppMotionV2.decel`) with `18ms/digit`
///   stagger; digit-count changes expand/shrink smoothly via [AnimatedSize].
/// - Enforces `FontFeature.tabularFigures()` for zero horizontal jitter.
/// - Degrades to a `120ms` opacity cross-fade under Reduced Motion.
class RollingMoneyText extends StatefulWidget {
  const RollingMoneyText({
    super.key,
    required this.amountText,
    required this.numericValue,
    required this.style,
    this.prefix,
    this.symbol,
    this.symbolStyle,
    this.symbolGap = false,
  });

  /// Formatted numeric string without currency symbol, e.g. `'240.00'`, `'2,880.00'`.
  final String amountText;

  /// Numeric magnitude used to determine roll direction (up vs. down).
  final double numericValue;

  /// Main digit text style (automatically enforces `tabularFigures`).
  final TextStyle style;

  /// Optional leading prefix such as `'+ '`.
  final String? prefix;

  /// Optional currency symbol such as `'$'` or `'¥'`.
  final String? symbol;

  /// Style for [symbol] (defaults to [style]).
  final TextStyle? symbolStyle;

  /// Whether to insert a space between [symbol] and [amountText].
  final bool symbolGap;

  @override
  State<RollingMoneyText> createState() => _RollingMoneyTextState();
}

class _RollingMoneyTextState extends State<RollingMoneyText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_onStatus);

  String _previousAmount = '';
  double _previousValue = 0;
  bool _increasing = true;
  bool _animating = false;
  int _totalMs = AppMotionV2.roll.inMilliseconds;

  @override
  void initState() {
    super.initState();
    _previousAmount = widget.amountText;
    _previousValue = widget.numericValue;
  }

  @override
  void didUpdateWidget(covariant RollingMoneyText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amountText == widget.amountText) {
      _previousValue = widget.numericValue;
      return;
    }
    _previousAmount = oldWidget.amountText;
    _increasing = widget.numericValue >= _previousValue;
    _previousValue = widget.numericValue;

    if (AppMotionV2.isReduced(context)) {
      _animating = false;
      _controller.stop();
      return;
    }

    final digitCount = _countDigits(widget.amountText);
    final staggerSpan =
        (digitCount > 1 ? digitCount - 1 : 0) *
        AppMotionV2.digitStaggerStep.inMilliseconds;
    _totalMs = AppMotionV2.roll.inMilliseconds + staggerSpan;
    _controller.duration = Duration(milliseconds: _totalMs);
    _animating = true;
    _controller.forward(from: 0.0);
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _animating = false;
        _previousAmount = widget.amountText;
      });
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  static bool _isDigit(String ch) =>
      ch.length == 1 && ch.codeUnitAt(0) >= 0x30 && ch.codeUnitAt(0) <= 0x39;

  static int _countDigits(String text) {
    var count = 0;
    for (final ch in text.characters) {
      if (_isDigit(ch)) count++;
    }
    return count;
  }

  Widget _buildSettled(TextStyle digitStyle, TextStyle symStyle) {
    final children = <InlineSpan>[
      if (widget.prefix != null) TextSpan(text: widget.prefix, style: symStyle),
      if (widget.symbol != null) TextSpan(text: widget.symbol, style: symStyle),
      if (widget.symbol != null && widget.symbolGap)
        TextSpan(text: ' ', style: symStyle),
      TextSpan(text: widget.amountText),
    ];
    return Text.rich(
      TextSpan(children: children),
      style: digitStyle,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.fade,
    );
  }

  @override
  Widget build(BuildContext context) {
    final digitStyle = widget.style.tabular;
    final symStyle = (widget.symbolStyle ?? digitStyle).tabular;
    final reduced = AppMotionV2.isReduced(context);

    if (reduced) {
      return AnimatedSwitcher(
        duration: AppMotionV2.reduced,
        child: KeyedSubtree(
          key: ValueKey(
            '${widget.prefix ?? ''}${widget.symbol ?? ''}${widget.amountText}',
          ),
          child: _buildSettled(digitStyle, symStyle),
        ),
      );
    }

    if (!_animating) {
      return AnimatedSize(
        duration: AppMotionV2.step,
        curve: AppMotionV2.decel,
        alignment: Alignment.centerLeft,
        child: _buildSettled(digitStyle, symStyle),
      );
    }

    final fontSize = digitStyle.fontSize ?? 16.0;
    final heightFactor = digitStyle.height ?? 1.15;
    final slotHeight = fontSize * heightFactor;
    final newChars = widget.amountText.characters.toList();
    final oldChars = _previousAmount.characters.toList();
    final rollMs = AppMotionV2.roll.inMilliseconds;
    final stepMs = AppMotionV2.digitStaggerStep.inMilliseconds;

    var digitOrdinal = 0;
    final slots = <Widget>[];
    for (var i = 0; i < newChars.length; i++) {
      final ch = newChars[i];
      if (!_isDigit(ch)) {
        slots.add(Text(ch, style: digitStyle, maxLines: 1, softWrap: false));
        continue;
      }
      final currentOrdinal = digitOrdinal++;
      final oldIdx = oldChars.length - (newChars.length - i);
      final oldCh =
          oldIdx >= 0 && oldIdx < oldChars.length && _isDigit(oldChars[oldIdx])
          ? oldChars[oldIdx]
          : null;
      final start = (currentOrdinal * stepMs) / _totalMs;
      final end = ((currentOrdinal * stepMs) + rollMs) / _totalMs;

      if (oldCh == ch) {
        slots.add(Text(ch, style: digitStyle, maxLines: 1, softWrap: false));
      } else {
        slots.add(
          _DigitRollSlot(
            animation: _controller,
            oldChar: oldCh,
            newChar: ch,
            start: start,
            end: end,
            increasing: _increasing,
            slotHeight: slotHeight,
            style: digitStyle,
          ),
        );
      }
    }

    return AnimatedSize(
      duration: AppMotionV2.step,
      curve: AppMotionV2.decel,
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            if (widget.prefix != null)
              Text(
                widget.prefix!,
                style: symStyle,
                maxLines: 1,
                softWrap: false,
              ),
            if (widget.symbol != null)
              Text(
                widget.symbol!,
                style: symStyle,
                maxLines: 1,
                softWrap: false,
              ),
            if (widget.symbol != null && widget.symbolGap)
              Text(' ', style: symStyle, maxLines: 1, softWrap: false),
            ...slots,
          ],
        ),
      ),
    );
  }
}

class _DigitRollSlot extends StatelessWidget {
  const _DigitRollSlot({
    required this.animation,
    required this.oldChar,
    required this.newChar,
    required this.start,
    required this.end,
    required this.increasing,
    required this.slotHeight,
    required this.style,
  });

  final Animation<double> animation;
  final String? oldChar;
  final String newChar;
  final double start;
  final double end;
  final bool increasing;
  final double slotHeight;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final dir = increasing ? 1.0 : -1.0;
    return ClipRect(
      child: SizedBox(
        height: slotHeight,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final raw = end <= start
                ? 1.0
                : ((animation.value - start) / (end - start)).clamp(0.0, 1.0);
            final t = AppMotionV2.decel.transform(raw);
            final incomingY = (1.0 - t) * slotHeight * dir;
            final outgoingY = -t * slotHeight * dir;

            if (oldChar == null) {
              return Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, incomingY),
                  child: Align(
                    alignment: Alignment.center,
                    child: Text(
                      newChar,
                      style: style,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              );
            }

            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, outgoingY),
                  child: Opacity(
                    opacity: (1.0 - t).clamp(0.0, 1.0),
                    child: Text(
                      oldChar!,
                      style: style,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, incomingY),
                  child: Text(
                    newChar,
                    style: style,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
