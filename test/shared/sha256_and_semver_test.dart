import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/shared/semver.dart';
import 'package:subtrack/shared/sha256.dart';

void main() {
  group('Sha256Hasher (FIPS 180-4 vectors)', () {
    test('matches standard NIST SHA-256 test vectors', () {
      expect(
        sha256Hex(const []),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        sha256Hex(utf8.encode('abc')),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        sha256Hex(
          utf8.encode(
            'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
          ),
        ),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
      expect(
        sha256Hex(
          utf8.encode(
            'abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmno'
            'ijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu',
          ),
        ),
        'cf5b16a778af8380036ce59e7b0492370b249b11e8f07a51afac45037afee9d1',
      );
    });

    test(
      'streaming chunked updates equal single-shot hash and file hash',
      () async {
        final data = List<int>.generate(10000, (i) => (i * 31 + 17) & 0xff);
        final expected = sha256Hex(data);

        final hasher = Sha256Hasher();
        for (var i = 0; i < data.length; i += 73) {
          final end = (i + 73).clamp(0, data.length);
          hasher.add(data.sublist(i, end));
        }
        expect(hasher.finalizeHex(), expected);

        final tmpDir = await Directory.systemTemp.createTemp('sha256-test-');
        try {
          final file = File('${tmpDir.path}/sample.bin');
          await file.writeAsBytes(data);
          expect(await sha256FileHex(file), expected);
        } finally {
          await tmpDir.delete(recursive: true);
        }
      },
    );

    test(
      'normalizeSha256Hex and constantTimeDigestEquals validate strictly',
      () {
        const upper =
            'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD';
        const lower =
            'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
        const different =
            'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ae';

        expect(normalizeSha256Hex(upper), lower);
        expect(normalizeSha256Hex('too-short'), isNull);
        expect(normalizeSha256Hex('z' * 64), isNull);
        expect(constantTimeDigestEquals(lower, upper), isTrue);
        expect(constantTimeDigestEquals(lower, different), isFalse);
        expect(constantTimeDigestEquals(lower, 'invalid'), isFalse);
      },
    );
  });

  group('SemVer', () {
    test('parses valid SemVer 2.0.0 strings and rejects malformed ones', () {
      expect(SemVer.tryParse('0.1.0')?.canonical, '0.1.0');
      expect(
        SemVer.tryParse('1.2.3-beta.1+build.9')?.canonical,
        '1.2.3-beta.1',
      );

      expect(SemVer.tryParse('v1.0.0'), isNull);
      expect(SemVer.tryParse('01.0.0'), isNull);
      expect(SemVer.tryParse('1.0'), isNull);
      expect(SemVer.tryParse('1.0.0-01'), isNull);
      expect(SemVer.tryParse(''), isNull);
    });

    test('orders versions according to SemVer 2.0.0 precedence', () {
      final ordered = [
        '0.1.0-alpha',
        '0.1.0-alpha.1',
        '0.1.0-alpha.beta',
        '0.1.0-beta',
        '0.1.0-beta.2',
        '0.1.0-beta.11',
        '0.1.0-rc.1',
        '0.1.0',
        '0.1.1',
        '0.2.0',
        '1.0.0',
        '1.0.0+999',
      ].map(SemVer.parse).toList();

      for (var i = 0; i < ordered.length - 1; i++) {
        final a = ordered[i];
        final b = ordered[i + 1];
        if (a.canonical == b.canonical) {
          expect(a.compareTo(b), 0);
        } else {
          expect(a.compareTo(b), lessThan(0), reason: '$a should be < $b');
        }
      }
    });

    test('isNewerRelease enforces strict anti-downgrade semantics', () {
      expect(
        SemVer.isNewerRelease(
          currentVersion: SemVer.parse('0.1.0'),
          currentBuild: 1,
          remoteVersion: SemVer.parse('0.2.0'),
          remoteBuild: 1,
        ),
        isTrue,
      );
      expect(
        SemVer.isNewerRelease(
          currentVersion: SemVer.parse('0.1.0'),
          currentBuild: 1,
          remoteVersion: SemVer.parse('0.1.0'),
          remoteBuild: 2,
        ),
        isTrue,
      );
      expect(
        SemVer.isNewerRelease(
          currentVersion: SemVer.parse('0.1.0'),
          currentBuild: 2,
          remoteVersion: SemVer.parse('0.1.0'),
          remoteBuild: 2,
        ),
        isFalse,
      );
      expect(
        SemVer.isNewerRelease(
          currentVersion: SemVer.parse('0.2.0'),
          currentBuild: 1,
          remoteVersion: SemVer.parse('0.1.9'),
          remoteBuild: 99,
        ),
        isFalse,
      );
    });
  });
}
