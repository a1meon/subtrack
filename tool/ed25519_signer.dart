import 'dart:convert';
import 'dart:typed_data';

import 'package:subtrack/reader/ed25519.dart';

/// RFC 8032 Ed25519 signing helpers for the offline rule signing CLI
/// (`tool/sign_rules.dart`) and unit tests. Never imported by `lib/`.

/// Derives the 32-byte Ed25519 public key from a 32-byte private [seed].
Uint8List ed25519PublicKeyFromSeed(Uint8List seed) {
  if (seed.length != 32) {
    throw ArgumentError.value(seed.length, 'seed', 'must be 32 bytes');
  }
  final expanded = sha512(seed);
  final scalar = _clampedScalar(expanded);
  return Ed25519Point.base.multiply(scalar).encode();
}

/// Produces the 64-byte RFC 8032 Ed25519 signature of [message] using a
/// 32-byte private [seed].
Uint8List ed25519Sign({required Uint8List message, required Uint8List seed}) {
  if (seed.length != 32) {
    throw ArgumentError.value(seed.length, 'seed', 'must be 32 bytes');
  }
  final expanded = sha512(seed);
  final scalar = _clampedScalar(expanded);
  final prefix = Uint8List.sublistView(expanded, 32, 64);
  final publicKey = Ed25519Point.base.multiply(scalar).encode();

  final rInput = Uint8List(32 + message.length)
    ..setRange(0, 32, prefix)
    ..setRange(32, 32 + message.length, message);
  final r = littleEndianToBigInt(sha512(rInput)) % ed25519Order;
  final rBytes = Ed25519Point.base.multiply(r).encode();

  final kInput = Uint8List(64 + message.length)
    ..setRange(0, 32, rBytes)
    ..setRange(32, 64, publicKey)
    ..setRange(64, 64 + message.length, message);
  final k = littleEndianToBigInt(sha512(kInput)) % ed25519Order;
  final s = (r + k * scalar) % ed25519Order;
  final sBytes = bigIntToLittleEndian(s, 32);

  return Uint8List(64)
    ..setRange(0, 32, rBytes)
    ..setRange(32, 64, sBytes);
}

/// Returns a copy of [document] with its `signature` field set to the
/// Base64 Ed25519 signature of [canonicalRulePayload].
Map<String, Object?> signRuleDocument(
  Map<String, Object?> document,
  Uint8List seed,
) {
  final payload = canonicalRulePayload(document);
  final sig = ed25519Sign(message: payload, seed: seed);
  return <String, Object?>{...document, 'signature': base64Encode(sig)};
}

BigInt _clampedScalar(Uint8List expanded) {
  final bytes = Uint8List.fromList(expanded.sublist(0, 32));
  bytes[0] &= 248;
  bytes[31] &= 127;
  bytes[31] |= 64;
  return littleEndianToBigInt(bytes);
}
