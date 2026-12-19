import 'dart:math' as math;
import 'dart:ui';

/// Immutable SVG vector glyph specification for synchronous, 100% offline
/// rendering on Flutter's [Canvas] with zero external dependencies.
class SvgGlyphData {
  const SvgGlyphData({
    required this.pathData,
    this.viewBox = const Rect.fromLTWH(0, 0, 24, 24),
    this.evenOdd = false,
    this.opticalScale = 0.80,
  });

  /// SVG path `d` command string (supports M/L/H/V/C/S/Q/T/A/Z, upper & lower).
  final String pathData;

  /// Intrinsic SVG `viewBox` coordinate space.
  final Rect viewBox;

  /// When true, applies [PathFillType.evenOdd] to preserve compound cutouts.
  final bool evenOdd;

  /// Target visual fill ratio inside the square avatar box when rendered bare
  /// (monochrome without a surrounding swatch tile). Tuned per silhouette so
  /// wide, tall, circular, and fine-detail marks align with equal optical weight.
  final double opticalScale;
}

/// Parses an SVG path `d` string into a Flutter [Path].
///
/// Implements the full SVG 1.1 / 2 path grammar including compact minified
/// tokenization (glued negative numbers, leading dots, scientific notation,
/// implicit repeated commands, and glued elliptical-arc flags such as
/// `a1 1 0 002 0`).
Path parseSvgPath(String d, {bool evenOdd = false}) {
  final path = Path()
    ..fillType = evenOdd ? PathFillType.evenOdd : PathFillType.nonZero;
  final scanner = _SvgPathScanner(d);

  var currentX = 0.0;
  var currentY = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  var lastControlX = 0.0;
  var lastControlY = 0.0;
  String? lastCmd;
  String? cmd;

  while (true) {
    final nextCmd = scanner.readCommand();
    if (nextCmd != null) {
      cmd = nextCmd;
    } else if (cmd == null || !scanner.hasNumber()) {
      break;
    } else {
      // Implicitly repeated command; per SVG spec, M -> L and m -> l.
      if (cmd == 'M') {
        cmd = 'L';
      } else if (cmd == 'm') {
        cmd = 'l';
      }
    }

    switch (cmd) {
      case 'M':
      case 'm':
        final isRel = cmd == 'm';
        final x = scanner.readNumber() + (isRel ? currentX : 0.0);
        final y = scanner.readNumber() + (isRel ? currentY : 0.0);
        path.moveTo(x, y);
        currentX = x;
        currentY = y;
        startX = x;
        startY = y;
        lastControlX = x;
        lastControlY = y;
        lastCmd = cmd;

      case 'L':
      case 'l':
        final isRel = cmd == 'l';
        final x = scanner.readNumber() + (isRel ? currentX : 0.0);
        final y = scanner.readNumber() + (isRel ? currentY : 0.0);
        path.lineTo(x, y);
        currentX = x;
        currentY = y;
        lastControlX = x;
        lastControlY = y;
        lastCmd = cmd;

      case 'H':
      case 'h':
        final isRel = cmd == 'h';
        final x = scanner.readNumber() + (isRel ? currentX : 0.0);
        path.lineTo(x, currentY);
        currentX = x;
        lastControlX = currentX;
        lastControlY = currentY;
        lastCmd = cmd;

      case 'V':
      case 'v':
        final isRel = cmd == 'v';
        final y = scanner.readNumber() + (isRel ? currentY : 0.0);
        path.lineTo(currentX, y);
        currentY = y;
        lastControlX = currentX;
        lastControlY = currentY;
        lastCmd = cmd;

      case 'C':
      case 'c':
        final isRel = cmd == 'c';
        final ox = isRel ? currentX : 0.0;
        final oy = isRel ? currentY : 0.0;
        final x1 = scanner.readNumber() + ox;
        final y1 = scanner.readNumber() + oy;
        final x2 = scanner.readNumber() + ox;
        final y2 = scanner.readNumber() + oy;
        final x = scanner.readNumber() + ox;
        final y = scanner.readNumber() + oy;
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastControlX = x2;
        lastControlY = y2;
        currentX = x;
        currentY = y;
        lastCmd = cmd;

      case 'S':
      case 's':
        final isRel = cmd == 's';
        final ox = isRel ? currentX : 0.0;
        final oy = isRel ? currentY : 0.0;
        final reflect =
            lastCmd == 'C' ||
            lastCmd == 'c' ||
            lastCmd == 'S' ||
            lastCmd == 's';
        final x1 = reflect ? 2 * currentX - lastControlX : currentX;
        final y1 = reflect ? 2 * currentY - lastControlY : currentY;
        final x2 = scanner.readNumber() + ox;
        final y2 = scanner.readNumber() + oy;
        final x = scanner.readNumber() + ox;
        final y = scanner.readNumber() + oy;
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastControlX = x2;
        lastControlY = y2;
        currentX = x;
        currentY = y;
        lastCmd = cmd;

      case 'Q':
      case 'q':
        final isRel = cmd == 'q';
        final ox = isRel ? currentX : 0.0;
        final oy = isRel ? currentY : 0.0;
        final x1 = scanner.readNumber() + ox;
        final y1 = scanner.readNumber() + oy;
        final x = scanner.readNumber() + ox;
        final y = scanner.readNumber() + oy;
        path.quadraticBezierTo(x1, y1, x, y);
        lastControlX = x1;
        lastControlY = y1;
        currentX = x;
        currentY = y;
        lastCmd = cmd;

      case 'T':
      case 't':
        final isRel = cmd == 't';
        final ox = isRel ? currentX : 0.0;
        final oy = isRel ? currentY : 0.0;
        final reflect =
            lastCmd == 'Q' ||
            lastCmd == 'q' ||
            lastCmd == 'T' ||
            lastCmd == 't';
        final x1 = reflect ? 2 * currentX - lastControlX : currentX;
        final y1 = reflect ? 2 * currentY - lastControlY : currentY;
        final x = scanner.readNumber() + ox;
        final y = scanner.readNumber() + oy;
        path.quadraticBezierTo(x1, y1, x, y);
        lastControlX = x1;
        lastControlY = y1;
        currentX = x;
        currentY = y;
        lastCmd = cmd;

      case 'A':
      case 'a':
        final isRel = cmd == 'a';
        final ox = isRel ? currentX : 0.0;
        final oy = isRel ? currentY : 0.0;
        final rx = scanner.readNumber().abs();
        final ry = scanner.readNumber().abs();
        final xAxisRotation = scanner.readNumber();
        final largeArc = scanner.readFlag();
        final sweep = scanner.readFlag();
        final x = scanner.readNumber() + ox;
        final y = scanner.readNumber() + oy;
        if (rx == 0 || ry == 0) {
          path.lineTo(x, y);
        } else {
          path.arcToPoint(
            Offset(x, y),
            radius: Radius.elliptical(rx, ry),
            rotation: xAxisRotation,
            largeArc: largeArc,
            clockwise: sweep,
          );
        }
        currentX = x;
        currentY = y;
        lastControlX = x;
        lastControlY = y;
        lastCmd = cmd;

      case 'Z':
      case 'z':
        path.close();
        currentX = startX;
        currentY = startY;
        lastControlX = currentX;
        lastControlY = currentY;
        lastCmd = cmd;
        cmd = null;

      default:
        throw FormatException('Unsupported SVG path command: $cmd');
    }
  }

  return path;
}

/// Cache of parsed [Path] instances + tight ink bounds for fast synchronous
/// painting with zero per-frame allocation.
class SvgGlyphCache {
  SvgGlyphCache._();

  static final Map<SvgGlyphData, ({Path path, Rect bounds})> _cache = {};

  static ({Path path, Rect bounds}) resolve(SvgGlyphData glyph) {
    return _cache.putIfAbsent(glyph, () {
      final path = parseSvgPath(glyph.pathData, evenOdd: glyph.evenOdd);
      final bounds = path.getBounds();
      return (path: path, bounds: bounds.isEmpty ? glyph.viewBox : bounds);
    });
  }

  /// Paints [glyph] centered inside [size] using [color].
  ///
  /// When [contained] is true (e.g. inside a user-selected color swatch box),
  /// scales slightly smaller to preserve balanced padding inside the tile.
  static void paint(
    Canvas canvas,
    Size size,
    SvgGlyphData glyph, {
    required Color color,
    bool contained = false,
  }) {
    final resolved = resolve(glyph);
    final bounds = resolved.bounds;
    final maxDim = math.max(bounds.width, bounds.height);
    if (maxDim <= 0) return;

    final targetScale = contained
        ? (glyph.opticalScale * 0.72).clamp(0.48, 0.64)
        : glyph.opticalScale;
    final scale = (size.shortestSide * targetScale) / maxDim;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale, scale);
    canvas.translate(-bounds.center.dx, -bounds.center.dy);
    canvas.drawPath(resolved.path, paint);
    canvas.restore();
  }
}

class _SvgPathScanner {
  _SvgPathScanner(this.source);

  final String source;
  int _pos = 0;

  void _skipSeparators() {
    while (_pos < source.length) {
      final ch = source.codeUnitAt(_pos);
      // space, tab, newline, cr, comma
      if (ch == 0x20 || ch == 0x09 || ch == 0x0A || ch == 0x0D || ch == 0x2C) {
        _pos++;
      } else {
        break;
      }
    }
  }

  String? readCommand() {
    _skipSeparators();
    if (_pos >= source.length) return null;
    final ch = source.codeUnitAt(_pos);
    final isAlpha = (ch >= 0x41 && ch <= 0x5A) || (ch >= 0x61 && ch <= 0x7A);
    if (!isAlpha) return null;
    _pos++;
    return String.fromCharCode(ch);
  }

  bool hasNumber() {
    _skipSeparators();
    if (_pos >= source.length) return false;
    final ch = source.codeUnitAt(_pos);
    return (ch >= 0x30 && ch <= 0x39) ||
        ch == 0x2D || // -
        ch == 0x2B || // +
        ch == 0x2E; // .
  }

  bool readFlag() {
    _skipSeparators();
    if (_pos >= source.length) {
      throw const FormatException('Unexpected end of SVG path reading flag');
    }
    final ch = source.codeUnitAt(_pos);
    if (ch == 0x30) {
      _pos++;
      return false;
    }
    if (ch == 0x31) {
      _pos++;
      return true;
    }
    throw FormatException(
      'Invalid SVG arc flag "${source[_pos]}" at index $_pos',
    );
  }

  double readNumber() {
    _skipSeparators();
    if (_pos >= source.length) {
      throw const FormatException('Unexpected end of SVG path reading number');
    }
    final start = _pos;
    if (source.codeUnitAt(_pos) == 0x2B || source.codeUnitAt(_pos) == 0x2D) {
      _pos++;
    }
    var hasDigits = false;
    while (_pos < source.length && _isDigit(source.codeUnitAt(_pos))) {
      _pos++;
      hasDigits = true;
    }
    if (_pos < source.length && source.codeUnitAt(_pos) == 0x2E) {
      _pos++;
      while (_pos < source.length && _isDigit(source.codeUnitAt(_pos))) {
        _pos++;
        hasDigits = true;
      }
    }
    if (!hasDigits) {
      throw FormatException('Invalid SVG number at index $start');
    }
    if (_pos < source.length) {
      final exp = source.codeUnitAt(_pos);
      if (exp == 0x65 || exp == 0x45) {
        final expPos = _pos;
        _pos++;
        if (_pos < source.length &&
            (source.codeUnitAt(_pos) == 0x2B ||
                source.codeUnitAt(_pos) == 0x2D)) {
          _pos++;
        }
        var expDigits = false;
        while (_pos < source.length && _isDigit(source.codeUnitAt(_pos))) {
          _pos++;
          expDigits = true;
        }
        if (!expDigits) {
          _pos = expPos;
        }
      }
    }
    return double.parse(source.substring(start, _pos));
  }

  static bool _isDigit(int cu) => cu >= 0x30 && cu <= 0x39;
}
