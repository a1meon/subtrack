import 'package:flutter/foundation.dart';

/// Strict SemVer 2.0.0 value object with precedence ordering and
/// anti-downgrade release comparison.
@immutable
class SemVer implements Comparable<SemVer> {
  const SemVer({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease = const [],
    this.buildMetadata,
  });

  final int major;
  final int minor;
  final int patch;
  final List<String> preRelease;
  final String? buildMetadata;

  static final RegExp _pattern = RegExp(
    r'^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)'
    r'(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?'
    r'(?:\+([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?$',
  );

  static final RegExp _numericIdent = RegExp(r'^(0|[1-9][0-9]*)$');

  /// Parses a strict SemVer 2.0.0 string (`X.Y.Z[-pre][+build]`).
  ///
  /// Rejects leading `v`, leading zeroes on numeric core or prerelease
  /// identifiers, whitespace, and malformed characters.
  static SemVer? tryParse(String raw) {
    final trimmed = raw.trim();
    final match = _pattern.firstMatch(trimmed);
    if (match == null) return null;

    final major = int.tryParse(match.group(1)!);
    final minor = int.tryParse(match.group(2)!);
    final patch = int.tryParse(match.group(3)!);
    if (major == null || minor == null || patch == null) return null;

    final preRaw = match.group(4);
    final pre = <String>[];
    if (preRaw != null) {
      for (final part in preRaw.split('.')) {
        // SemVer 2.0.0 §9: numeric identifiers must not include leading zeroes.
        if (RegExp(r'^0[0-9]+$').hasMatch(part)) return null;
        pre.add(part);
      }
    }

    return SemVer(
      major: major,
      minor: minor,
      patch: patch,
      preRelease: List<String>.unmodifiable(pre),
      buildMetadata: match.group(5),
    );
  }

  /// Parses [raw] or throws a [FormatException].
  factory SemVer.parse(String raw) {
    final parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException('Invalid semantic version: "$raw"');
    }
    return parsed;
  }

  /// Canonical version string without build metadata (`X.Y.Z` or `X.Y.Z-pre`).
  String get canonical {
    final base = '$major.$minor.$patch';
    if (preRelease.isEmpty) return base;
    return '$base-${preRelease.join('.')}';
  }

  /// Compares two versions according to SemVer 2.0.0 §11 (build metadata is
  /// ignored for precedence).
  @override
  int compareTo(SemVer other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    if (preRelease.isEmpty && other.preRelease.isEmpty) return 0;
    // A normal version has higher precedence than a pre-release version.
    if (preRelease.isEmpty) return 1;
    if (other.preRelease.isEmpty) return -1;

    final len = preRelease.length < other.preRelease.length
        ? preRelease.length
        : other.preRelease.length;
    for (var i = 0; i < len; i++) {
      final a = preRelease[i];
      final b = other.preRelease[i];
      if (a == b) continue;
      final aNum = _numericIdent.hasMatch(a) ? int.tryParse(a) : null;
      final bNum = _numericIdent.hasMatch(b) ? int.tryParse(b) : null;
      if (aNum != null && bNum != null) {
        return aNum.compareTo(bNum);
      }
      // Numeric identifiers always have lower precedence than non-numeric.
      if (aNum != null) return -1;
      if (bNum != null) return 1;
      return a.compareTo(b);
    }
    return preRelease.length.compareTo(other.preRelease.length);
  }

  /// Compares `(version, buildNumber)` tuples for strict anti-downgrade checks.
  ///
  /// Returns `< 0` if `a < b`, `0` if equal, `> 0` if `a > b`.
  static int compareRelease({
    required SemVer aVersion,
    required int aBuild,
    required SemVer bVersion,
    required int bBuild,
  }) {
    final versionCmp = aVersion.compareTo(bVersion);
    if (versionCmp != 0) return versionCmp;
    return aBuild.compareTo(bBuild);
  }

  /// Returns `true` iff `(remoteVersion, remoteBuild)` is strictly newer than
  /// `(currentVersion, currentBuild)`.
  static bool isNewerRelease({
    required SemVer currentVersion,
    required int currentBuild,
    required SemVer remoteVersion,
    required int remoteBuild,
  }) =>
      compareRelease(
        aVersion: remoteVersion,
        aBuild: remoteBuild,
        bVersion: currentVersion,
        bBuild: currentBuild,
      ) >
      0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SemVer &&
          major == other.major &&
          minor == other.minor &&
          patch == other.patch &&
          listEquals(preRelease, other.preRelease) &&
          buildMetadata == other.buildMetadata;

  @override
  int get hashCode => Object.hash(
    major,
    minor,
    patch,
    Object.hashAll(preRelease),
    buildMetadata,
  );

  @override
  String toString() =>
      buildMetadata == null ? canonical : '$canonical+$buildMetadata';
}
