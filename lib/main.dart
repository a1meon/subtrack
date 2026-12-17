import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/demo_seed.dart';
import 'app/di.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO(B3): initialise Supabase when AppEnv has config.
  final container = ProviderContainer();
  await seedDemoData(container);
  // Rolls overdue subscriptions forward and schedules reminders (B1/B4).
  container.read(backendLifecycleProvider);
  runApp(
    UncontrolledProviderScope(container: container, child: const SubTrackApp()),
  );
}
