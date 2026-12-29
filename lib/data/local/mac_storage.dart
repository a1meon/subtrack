import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Permanent identity for the independent macOS build. Never probe the
/// original app's database, including during a failed first launch.
const macBundleId = 'app.subtrack.maclocal';
const _container = '/Library/Containers/$macBundleId/Data';
const _database = 'subscriptions_mac';

Future<String> macStoragePath(String home) async {
  if (!home.startsWith('/') ||
      home == '/' ||
      home.split('/').contains('..') ||
      (home.contains('/Library/Containers/') && !home.endsWith(_container))) {
    throw StateError('Unexpected application home');
  }
  // App Sandbox creates this container before Swift or Dart starts. HOME
  // can be the sandbox root or the account home, depending on the launcher.
  final root = Directory(home.endsWith(_container) ? home : '$home$_container');
  final canonical = await root.resolveSymbolicLinks();
  if (!canonical.endsWith(_container)) {
    throw StateError('Unexpected application container');
  }
  final directory = Directory(
    '$canonical/Library/Application Support/SubTrack',
  );
  await directory.create(recursive: true);
  if (await directory.resolveSymbolicLinks() != directory.path) {
    throw StateError('Unexpected storage directory');
  }
  final path = '${directory.path}/$_database.sqlite';
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final kind = await FileSystemEntity.type(
      '$path$suffix',
      followLinks: false,
    );
    if (kind != FileSystemEntityType.notFound &&
        kind != FileSystemEntityType.file) {
      throw StateError('Unexpected database location');
    }
  }
  return path;
}

DatabaseConnection openMacStorage() {
  if (!Platform.isMacOS) throw UnsupportedError('macOS only');
  return driftDatabase(
    name: _database,
    native: DriftNativeOptions(
      databasePath: () => macStoragePath(Platform.environment['HOME'] ?? ''),
      tempDirectoryPath: () async => Directory.systemTemp.path,
      setup: (db) {
        db.execute('PRAGMA busy_timeout=5000');
        db.execute('PRAGMA synchronous=FULL');
      },
    ),
  );
}
