import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injected only by the local iPhone target. The normal app uses its
/// configured authentication and has no access to these test controls.
typedef SyncPreview = ({
  ValueNotifier<bool> offline,
  Future<void> Function() connect,
});

final syncPreviewProvider = Provider<SyncPreview?>((ref) => null);
