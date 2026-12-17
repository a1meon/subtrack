import 'package:material_ui/material_ui.dart';

import '../app/theme/app_tokens.dart';
import '../domain/entities/platform.dart';

/// Monogram platform icon (docs/design/03). Full spec is task F2.
class PlatformMonogram extends StatelessWidget {
  const PlatformMonogram({super.key, required this.platform, this.size = 36});

  final Platform platform;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hex = dark ? platform.colorDark : platform.colorLight;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _parseHex(hex),
        borderRadius: BorderRadius.circular(context.tokens.radius.icon(size)),
      ),
      child: Text(
        platform.monogram,
        style: TextStyle(
          color: context.tokens.colors.textOnAccent,
          fontWeight: FontWeight.w600,
          fontSize: size * (platform.monogram.length > 1 ? 0.36 : 0.42),
        ),
      ),
    );
  }

  static Color _parseHex(String hex) =>
      Color(int.parse(hex.replaceFirst('#', 'FF'), radix: 16));
}
