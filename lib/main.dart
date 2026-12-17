import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO(B1/B3/B4): open the database, initialise Supabase (if AppEnv has
  // config), timezone data and notifications before runApp.
  runApp(const ProviderScope(child: SubTrackApp()));
}
