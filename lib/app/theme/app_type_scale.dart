/// One step of the type scale: font size, line height (both logical px)
/// and font weight (100–900), docs/design/01 §3.2.
class TypeSpec {
  const TypeSpec(this.fontSize, this.lineHeight, this.weight);

  final double fontSize;
  final double lineHeight;
  final int weight;
}

/// Semantic type scale for one form factor (mobile or desktop).
class AppTypeScale {
  const AppTypeScale({
    required this.display,
    required this.largeTitle,
    required this.title1,
    required this.title2,
    required this.headline,
    required this.body,
    required this.callout,
    required this.subhead,
    required this.footnote,
    required this.caption,
  });

  final TypeSpec display;
  final TypeSpec largeTitle;
  final TypeSpec title1;
  final TypeSpec title2;
  final TypeSpec headline;
  final TypeSpec body;
  final TypeSpec callout;
  final TypeSpec subhead;
  final TypeSpec footnote;
  final TypeSpec caption;
}
