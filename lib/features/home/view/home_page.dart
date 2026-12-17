import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/adaptive.dart';
import 'home_compact.dart';
import 'home_wide.dart';

/// Home (docs/design/04 §1, §6): single column on phones, list + detail
/// (with an icon rail) at medium widths, sidebar + list + detail on Mac.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final size = windowClassOf(context);
    return size.isCompact ? const HomeCompact() : HomeWide(size: size);
  }
}
