import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/demo_seed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO(B1/B3/B4): open the database, initialise Supabase (if AppEnv has
  // config), timezone data and notifications before runApp.
  final container = ProviderContainer();
  await seedDemoData(container);
  runApp(
    UncontrolledProviderScope(container: container, child: const SubTrackApp()),
  );
}
