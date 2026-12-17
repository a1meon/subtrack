import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/reader/ed25519.dart';
import 'package:subtrack/reader/rule_verifier.dart';

import '../../tool/ed25519_signer.dart';
import 'test_keys.dart';

Uint8List _hex(String input) {
  final clean = input.replaceAll(RegExp(r'\s+'), '');
  final out = Uint8List(clean.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

String _toHex(Uint8List bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('SHA-512', () {
    test('matches FIPS 180-4 empty and abc vectors', () {
      expect(
        _toHex(sha512(Uint8List(0))),
        'cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce'
        '47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e',
      );
      expect(
        _toHex(sha512(Uint8List.fromList(utf8.encode('abc')))),
        'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a'
        '2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f',
      );
    });
  });

  group('Ed25519 (RFC 8032 §7.1)', () {
    test('TEST 1: empty message', () {
      final seed = _hex(
        '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60',
      );
      final expectedPub = _hex(
        'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a',
      );
      final expectedSig = _hex(
        'e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e06522490155'
        '5fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b',
      );

      final pub = ed25519PublicKeyFromSeed(seed);
      expect(pub, expectedPub);

      final sig = ed25519Sign(message: Uint8List(0), seed: seed);
      expect(sig, expectedSig);
      expect(
        ed25519Verify(message: Uint8List(0), signature: sig, publicKey: pub),
        isTrue,
      );
    });

    test('TEST 2: 1-byte message 0x72', () {
      final seed = _hex(
        '4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb',
      );
      final expectedPub = _hex(
        '3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c',
      );
      final expectedSig = _hex(
        '92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da'
        '085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00',
      );
      final msg = Uint8List.fromList([0x72]);

      expect(ed25519PublicKeyFromSeed(seed), expectedPub);
      expect(ed25519Sign(message: msg, seed: seed), expectedSig);
      expect(
        ed25519Verify(
          message: msg,
          signature: expectedSig,
          publicKey: expectedPub,
        ),
        isTrue,
      );
    });

    test('TEST 3: 2-byte message 0xaf82', () {
      final seed = _hex(
        'c5aa8df43f9f837bedb7442f31dcb7b166d38535076f094b85ce3a2e0b4458f7',
      );
      final expectedPub = _hex(
        'fc51cd8e6218a1a38da47ed00230f0580816ed13ba3303ac5deb911548908025',
      );
      final expectedSig = _hex(
        '6291d657deec24024827e69c3abe01a30ce548a284743a445e3680d7db5ac3ac'
        '18ff9b538d16f290ae67f760984dc6594a7c15e9716ed28dc027beceea1ec40a',
      );
      final msg = Uint8List.fromList([0xaf, 0x82]);

      expect(ed25519PublicKeyFromSeed(seed), expectedPub);
      expect(ed25519Sign(message: msg, seed: seed), expectedSig);
      expect(
        ed25519Verify(
          message: msg,
          signature: expectedSig,
          publicKey: expectedPub,
        ),
        isTrue,
      );
    });

    test('rejects bit flip, wrong key, bad length and malleable S >= L', () {
      final msg = Uint8List.fromList(utf8.encode('subtrack-rule-payload'));
      final sig = ed25519Sign(message: msg, seed: testRulePrivateSeed);

      expect(
        ed25519Verify(
          message: msg,
          signature: sig,
          publicKey: testRulePublicKeyBytes,
        ),
        isTrue,
      );

      // Bit flip in signature.
      final flipped = Uint8List.fromList(sig)..[0] ^= 0x01;
      expect(
        ed25519Verify(
          message: msg,
          signature: flipped,
          publicKey: testRulePublicKeyBytes,
        ),
        isFalse,
      );

      // Wrong public key.
      expect(
        ed25519Verify(
          message: msg,
          signature: sig,
          publicKey: ed25519PublicKeyFromSeed(otherTestPrivateSeed),
        ),
        isFalse,
      );

      // Malleable signature: S' = S + L (still satisfies [S']B == [S]B).
      final sOrig = littleEndianToBigInt(Uint8List.sublistView(sig, 32, 64));
      final malleableS = bigIntToLittleEndian(sOrig + ed25519Order, 32);
      final malleableSig = Uint8List.fromList(sig)
        ..setRange(32, 64, malleableS);
      expect(
        ed25519Verify(
          message: msg,
          signature: malleableSig,
          publicKey: testRulePublicKeyBytes,
        ),
        isFalse,
      );

      // Short key / short signature.
      expect(
        ed25519Verify(
          message: msg,
          signature: Uint8List(63),
          publicKey: testRulePublicKeyBytes,
        ),
        isFalse,
      );
      expect(
        ed25519Verify(message: msg, signature: sig, publicKey: Uint8List(31)),
        isFalse,
      );
    });
  });

  group('RuleVerifier', () {
    final sampleRule = <String, Object?>{
      'schema': 1,
      'platformId': 'chatgpt',
      'version': 2,
      'allowedHosts': ['chatgpt.com'],
      'login': {
        'url': 'https://chatgpt.com/auth/login',
        'loggedInWhen': {'urlMatches': r'^https://chatgpt\.com/$'},
      },
      'steps': const <Object?>[],
      'output': <String, Object?>{
        'planName': {'const': 'Plus'},
      },
    };

    test(
      'verifies valid signed rule regardless of key order or whitespace',
      () {
        final signed = signRuleDocument(sampleRule, testRulePrivateSeed);
        // Re-order top-level keys and pretty-print.
        final reordered = <String, Object?>{
          'signature': signed['signature'],
          'output': signed['output'],
          'steps': signed['steps'],
          'login': signed['login'],
          'allowedHosts': signed['allowedHosts'],
          'version': signed['version'],
          'platformId': signed['platformId'],
          'schema': signed['schema'],
        };
        final raw = const JsonEncoder.withIndent('    ').convert(reordered);

        final verifier = RuleVerifier(publicKeyBase64: testRulePublicKeyBase64);
        final result = verifier.verifyJsonString(raw, label: 'chatgpt');
        expect(result.isValid, isTrue);
        expect(result.failure, isNull);
      },
    );

    test('rejects tampered payload and emits observable failure', () {
      final signed = signRuleDocument(sampleRule, testRulePrivateSeed);
      final tampered = <String, Object?>{
        ...signed,
        'allowedHosts': ['evil.example'],
      };
      final failures = <(String, RuleVerificationResult)>[];
      final verifier = RuleVerifier(
        publicKeyBase64: testRulePublicKeyBase64,
        onFailure: (label, res) => failures.add((label, res)),
      );

      final result = verifier.verifyJsonObject(tampered, label: 'chatgpt');
      expect(result.isValid, isFalse);
      expect(result.failure, RuleVerificationFailure.signatureMismatch);
      expect(failures, hasLength(1));
      expect(failures.single.$1, 'chatgpt');
    });

    test(
      'rejects missing signature, wrong key and unconfigured public key',
      () {
        final verifier = RuleVerifier(publicKeyBase64: testRulePublicKeyBase64);
        expect(
          verifier.verifyJsonObject(sampleRule).failure,
          RuleVerificationFailure.missingSignature,
        );

        final signedWithOther = signRuleDocument(
          sampleRule,
          otherTestPrivateSeed,
        );
        expect(
          verifier.verifyJsonObject(signedWithOther).failure,
          RuleVerificationFailure.signatureMismatch,
        );

        final noKey = RuleVerifier(publicKeyBase64: '');
        expect(noKey.hasValidPublicKey, isFalse);
        expect(
          noKey.verifyJsonObject(signedWithOther).failure,
          RuleVerificationFailure.missingPublicKey,
        );

        final badKey = RuleVerifier(publicKeyBase64: 'not-base64!!!');
        expect(badKey.hasValidPublicKey, isFalse);
        expect(
          badKey.verifyJsonObject(signedWithOther).failure,
          RuleVerificationFailure.invalidPublicKey,
        );

        // 32 bytes that do not decode to a valid Ed25519 curve point (y >= p).
        final offCurveKey = RuleVerifier(
          publicKeyBase64: base64Encode(Uint8List(32)..fillRange(0, 32, 0xff)),
        );
        expect(offCurveKey.hasValidPublicKey, isFalse);
        expect(
          offCurveKey.verifyJsonObject(signedWithOther).failure,
          RuleVerificationFailure.invalidPublicKey,
        );
      },
    );

    test('redacts sensitive data in failure labels and malformed payloads', () {
      final observed = <String>[];
      final verifier = RuleVerifier(
        publicKeyBase64: testRulePublicKeyBase64,
        onFailure: (label, res) => observed.add('$label | ${res.detail}'),
      );

      final res = verifier.verifyJsonString(
        'Authorization: Bearer super-secret-token cookie=abc123',
        label: 'rule?token=topsecret123',
      );
      expect(res.isValid, isFalse);
      expect(res.failure, RuleVerificationFailure.malformedJson);
      expect(observed, hasLength(1));
      expect(observed.single, isNot(contains('super-secret-token')));
      expect(observed.single, isNot(contains('topsecret123')));
      expect(observed.single, isNot(contains('abc123')));
    });
  });
}
