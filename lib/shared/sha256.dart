import 'dart:io' show File;
import 'dart:typed_data';

/// Pure-Dart streaming FIPS 180-4 SHA-256 implementation with constant-time
/// hex digest comparison.
///
/// Used by the multi-source updater to verify streamed `.dmg` installers
/// without adding extra external dependencies to `pubspec.yaml`.
class Sha256Hasher {
  Sha256Hasher() : _state = Uint32List.fromList(_initialState);

  static const int _mask32 = 0xffffffff;

  static const List<int> _initialState = <int>[
    0x6a09e667,
    0xbb67ae85,
    0x3c6ef372,
    0xa54ff53a,
    0x510e527f,
    0x9b05688c,
    0x1f83d9ab,
    0x5be0cd19,
  ];

  static const List<int> _k = <int>[
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];

  final Uint32List _state;
  final Uint8List _buffer = Uint8List(64);
  final Uint32List _w = Uint32List(64);
  int _bufferLength = 0;
  int _totalBytes = 0;
  bool _finalized = false;

  /// Feeds [chunk] into the running SHA-256 digest.
  void add(List<int> chunk) {
    if (_finalized) {
      throw StateError('Sha256Hasher has already been finalized');
    }
    var offset = 0;
    final length = chunk.length;
    _totalBytes += length;

    if (_bufferLength > 0) {
      final needed = 64 - _bufferLength;
      if (length < needed) {
        _buffer.setRange(_bufferLength, _bufferLength + length, chunk);
        _bufferLength += length;
        return;
      }
      _buffer.setRange(_bufferLength, 64, chunk, 0);
      _processBlock(_buffer, 0);
      _bufferLength = 0;
      offset = needed;
    }

    while (offset + 64 <= length) {
      _processBlock(chunk, offset);
      offset += 64;
    }

    if (offset < length) {
      final remaining = length - offset;
      _buffer.setRange(0, remaining, chunk, offset);
      _bufferLength = remaining;
    }
  }

  /// Finalizes the hash and returns the 32-byte digest.
  Uint8List finalizeBytes() {
    if (_finalized) {
      throw StateError('Sha256Hasher has already been finalized');
    }
    _finalized = true;

    final bitLength = BigInt.from(_totalBytes) << 3;
    _buffer[_bufferLength++] = 0x80;

    if (_bufferLength > 56) {
      _buffer.fillRange(_bufferLength, 64, 0);
      _processBlock(_buffer, 0);
      _bufferLength = 0;
    }

    _buffer.fillRange(_bufferLength, 56, 0);
    for (var i = 0; i < 8; i++) {
      final shift = (7 - i) * 8;
      _buffer[56 + i] = ((bitLength >> shift) & BigInt.from(0xff)).toInt();
    }
    _processBlock(_buffer, 0);

    final out = Uint8List(32);
    final view = ByteData.sublistView(out);
    for (var i = 0; i < 8; i++) {
      view.setUint32(i * 4, _state[i]);
    }
    return out;
  }

  /// Finalizes the hash and returns the lowercase 64-character hex digest.
  String finalizeHex() => bytesToHex(finalizeBytes());

  void _processBlock(List<int> data, int offset) {
    final w = _w;
    for (var i = 0; i < 16; i++) {
      final j = offset + i * 4;
      w[i] =
          ((data[j] & 0xff) << 24) |
          ((data[j + 1] & 0xff) << 16) |
          ((data[j + 2] & 0xff) << 8) |
          (data[j + 3] & 0xff);
    }
    for (var i = 16; i < 64; i++) {
      final w15 = w[i - 15];
      final w2 = w[i - 2];
      final s0 = _rotr(w15, 7) ^ _rotr(w15, 18) ^ (w15 >>> 3);
      final s1 = _rotr(w2, 17) ^ _rotr(w2, 19) ^ (w2 >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask32;
    }

    var a = _state[0];
    var b = _state[1];
    var c = _state[2];
    var d = _state[3];
    var e = _state[4];
    var f = _state[5];
    var g = _state[6];
    var h = _state[7];

    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e & _mask32) & g);
      final temp1 = (h + s1 + ch + _k[i] + w[i]) & _mask32;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & _mask32;

      h = g;
      g = f;
      f = e;
      e = (d + temp1) & _mask32;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & _mask32;
    }

    _state[0] = (_state[0] + a) & _mask32;
    _state[1] = (_state[1] + b) & _mask32;
    _state[2] = (_state[2] + c) & _mask32;
    _state[3] = (_state[3] + d) & _mask32;
    _state[4] = (_state[4] + e) & _mask32;
    _state[5] = (_state[5] + f) & _mask32;
    _state[6] = (_state[6] + g) & _mask32;
    _state[7] = (_state[7] + h) & _mask32;
  }

  static int _rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & _mask32;
}

/// Computes the lowercase 64-character SHA-256 hex digest of [bytes].
String sha256Hex(List<int> bytes) {
  final hasher = Sha256Hasher()..add(bytes);
  return hasher.finalizeHex();
}

/// Streams [file] and returns its lowercase 64-character SHA-256 hex digest.
Future<String> sha256FileHex(File file) async {
  final hasher = Sha256Hasher();
  await for (final chunk in file.openRead()) {
    hasher.add(chunk);
  }
  return hasher.finalizeHex();
}

/// Encodes [bytes] as lowercase hexadecimal.
String bytesToHex(List<int> bytes) {
  final buffer = StringBuffer();
  for (final b in bytes) {
    buffer.write((b & 0xff).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

final RegExp _sha256HexPattern = RegExp(r'^[0-9a-fA-F]{64}$');

/// Validates and normalizes a 64-character hex SHA-256 string to lowercase.
/// Returns `null` if malformed.
String? normalizeSha256Hex(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (!_sha256HexPattern.hasMatch(trimmed)) return null;
  return trimmed.toLowerCase();
}

/// Constant-time string comparison for fixed-length normalized digests.
bool constantTimeDigestEquals(String actualHex, String expectedHex) {
  final a = normalizeSha256Hex(actualHex);
  final b = normalizeSha256Hex(expectedHex);
  if (a == null || b == null || a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
