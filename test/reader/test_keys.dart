import 'dart:convert';
import 'dart:typed_data';

import '../../tool/ed25519_signer.dart';

/// Deterministic Ed25519 key material used ONLY by unit tests.
///
/// Never imported by `lib/` and never used to sign production rule packages.
final Uint8List testRulePrivateSeed = Uint8List.fromList(
  List<int>.generate(32, (i) => (i * 7 + 13) & 0xff),
);

final Uint8List testRulePublicKeyBytes = ed25519PublicKeyFromSeed(
  testRulePrivateSeed,
);

final String testRulePublicKeyBase64 = base64Encode(testRulePublicKeyBytes);

/// A second unrelated keypair for wrong-key verification tests.
final Uint8List otherTestPrivateSeed = Uint8List.fromList(
  List<int>.generate(32, (i) => (i * 11 + 5) & 0xff),
);

final String otherTestPublicKeyBase64 = base64Encode(
  ed25519PublicKeyFromSeed(otherTestPrivateSeed),
);
