import 'dart:convert';
import 'dart:typed_data';

/// Pure-Dart Ed25519 signature verification (RFC 8032) and deterministic
/// canonical JSON serialization for reader rule packages
/// (docs/architecture.md §3.3).
///
/// Only verification primitives live in `lib/`; signing and key generation
/// stay out of the shipped app (`tool/sign_rules.dart`).

/// Field prime `p = 2^255 - 19`.
final BigInt ed25519Prime = (BigInt.one << 255) - BigInt.from(19);

/// Subgroup order `L = 2^252 + 27742317777372353535851937790883648493`.
final BigInt ed25519Order =
    (BigInt.one << 252) +
    BigInt.parse('27742317777372353535851937790883648493');

/// Twisted Edwards constant `d = -121665 / 121666 mod p`.
final BigInt _curveD = _modP(-BigInt.from(121665) * _invP(BigInt.from(121666)));

/// `sqrt(-1) mod p = 2^((p - 1) / 4) mod p`.
final BigInt _sqrtMinusOne = BigInt.two.modPow(
  (ed25519Prime - BigInt.one) >> 2,
  ed25519Prime,
);

/// Extended twisted Edwards point `(x, y, z, t)` with `X = x/z, Y = y/z, XY = t/z`.
class Ed25519Point {
  const Ed25519Point(this.x, this.y, this.z, this.t);

  final BigInt x;
  final BigInt y;
  final BigInt z;
  final BigInt t;

  static final Ed25519Point identity = Ed25519Point(
    BigInt.zero,
    BigInt.one,
    BigInt.one,
    BigInt.zero,
  );

  /// Standard RFC 8032 base point `B`.
  static final Ed25519Point base = _computeBasePoint();

  static Ed25519Point _computeBasePoint() {
    final y = _modP(BigInt.from(4) * _invP(BigInt.from(5)));
    final x = _recoverX(y, false)!;
    return Ed25519Point(x, y, BigInt.one, _modP(x * y));
  }

  /// Adds [other] to `this` using complete unified Edwards addition.
  Ed25519Point add(Ed25519Point other) {
    final a = _modP((y - x) * (other.y - other.x));
    final b = _modP((y + x) * (other.y + other.x));
    final c = _modP(BigInt.two * _curveD * t * other.t);
    final d = _modP(BigInt.two * z * other.z);
    final e = _modP(b - a);
    final f = _modP(d - c);
    final g = _modP(d + c);
    final h = _modP(b + a);
    return Ed25519Point(_modP(e * f), _modP(g * h), _modP(f * g), _modP(e * h));
  }

  /// Scalar multiplication `[scalar] * this` (double-and-add).
  Ed25519Point multiply(BigInt scalar) {
    var result = identity;
    var addend = this;
    var k = scalar;
    while (k > BigInt.zero) {
      if (k.isOdd) result = result.add(addend);
      addend = addend.add(addend);
      k >>= 1;
    }
    return result;
  }

  /// Encodes this point into 32 little-endian bytes (RFC 8032 §5.1.2).
  Uint8List encode() {
    final invZ = _invP(z);
    final px = _modP(x * invZ);
    final py = _modP(y * invZ);
    final bytes = bigIntToLittleEndian(py, 32);
    if (px.isOdd) bytes[31] |= 0x80;
    return bytes;
  }

  /// Strict RFC 8032 §5.1.3 point decoding; returns `null` if non-canonical
  /// or not on the curve.
  static Ed25519Point? decode(Uint8List bytes) {
    if (bytes.length != 32) return null;
    final copy = Uint8List.fromList(bytes);
    final xOdd = (copy[31] & 0x80) != 0;
    copy[31] &= 0x7f;
    final y = littleEndianToBigInt(copy);
    if (y >= ed25519Prime) return null;
    final x = _recoverX(y, xOdd);
    if (x == null) return null;
    return Ed25519Point(x, y, BigInt.one, _modP(x * y));
  }

  /// Projective equality check without needing modular inversion.
  bool samePoint(Ed25519Point other) {
    return _modP(x * other.z) == _modP(other.x * z) &&
        _modP(y * other.z) == _modP(other.y * z);
  }
}

/// Verifies an Ed25519 [signature] (64 bytes) on [message] under [publicKey]
/// (32 bytes) following RFC 8032 §5.1.7.
///
/// Rejects malformed lengths, non-canonical encodings, and malleable
/// signatures where `S >= L`.
bool ed25519Verify({
  required Uint8List message,
  required Uint8List signature,
  required Uint8List publicKey,
}) {
  if (publicKey.length != 32 || signature.length != 64) return false;
  final a = Ed25519Point.decode(publicKey);
  if (a == null) return false;
  final rBytes = Uint8List.sublistView(signature, 0, 32);
  final sBytes = Uint8List.sublistView(signature, 32, 64);
  final r = Ed25519Point.decode(rBytes);
  if (r == null) return false;
  final s = littleEndianToBigInt(sBytes);
  if (s >= ed25519Order) return false;

  final digestInput = Uint8List(64 + message.length)
    ..setRange(0, 32, rBytes)
    ..setRange(32, 64, publicKey)
    ..setRange(64, 64 + message.length, message);
  final h = littleEndianToBigInt(sha512(digestInput)) % ed25519Order;

  final lhs = Ed25519Point.base.multiply(s);
  final rhs = r.add(a.multiply(h));
  return lhs.samePoint(rhs);
}

/// Serializes a decoded JSON object canonically for rule signing/verification:
/// removes the top-level `signature` entry, recursively sorts object keys in
/// lexicographical order, and encodes compact UTF-8 JSON.
Uint8List canonicalRulePayload(Map<String, Object?> document) {
  final stripped = <String, Object?>{
    for (final entry in document.entries)
      if (entry.key != 'signature') entry.key: entry.value,
  };
  final normalized = _sortKeys(stripped);
  return Uint8List.fromList(utf8.encode(jsonEncode(normalized)));
}

Object? _sortKeys(Object? value) {
  if (value is Map) {
    final keys = [for (final k in value.keys) k.toString()]..sort();
    return <String, Object?>{for (final k in keys) k: _sortKeys(value[k])};
  }
  if (value is List) {
    return [for (final item in value) _sortKeys(item)];
  }
  return value;
}

/// Converts little-endian [bytes] to an unsigned [BigInt].
BigInt littleEndianToBigInt(Uint8List bytes) {
  var value = BigInt.zero;
  for (var i = bytes.length - 1; i >= 0; i--) {
    value = (value << 8) | BigInt.from(bytes[i]);
  }
  return value;
}

/// Encodes non-negative [value] as [length] little-endian bytes.
Uint8List bigIntToLittleEndian(BigInt value, int length) {
  final out = Uint8List(length);
  var v = value;
  for (var i = 0; i < length; i++) {
    out[i] = (v & BigInt.from(0xff)).toInt();
    v >>= 8;
  }
  return out;
}

BigInt _modP(BigInt value) {
  final r = value % ed25519Prime;
  return r.isNegative ? r + ed25519Prime : r;
}

BigInt _invP(BigInt value) =>
    _modP(value).modPow(ed25519Prime - BigInt.two, ed25519Prime);

BigInt? _recoverX(BigInt y, bool xOdd) {
  final y2 = _modP(y * y);
  final u = _modP(y2 - BigInt.one);
  final v = _modP(_curveD * y2 + BigInt.one);
  final v3 = _modP(v * v * v);
  final v7 = _modP(v3 * v3 * v);
  var x = _modP(
    u *
        v3 *
        _modP(u * v7)
            .modPow((ed25519Prime - BigInt.from(5)) >> 3, ed25519Prime),
  );
  final check = _modP(v * x * x);
  if (check != u) {
    if (check == _modP(-u)) {
      x = _modP(x * _sqrtMinusOne);
    } else {
      return null;
    }
  }
  if (x == BigInt.zero && xOdd) return null;
  if (x.isOdd != xOdd) x = _modP(-x);
  return x;
}

// ---------------------------------------------------------------------------
// FIPS 180-4 SHA-512 (32-bit word pairs for cross-platform precision).
// Constants are derived mathematically from the first 80 prime numbers.
// ---------------------------------------------------------------------------

final List<_U64> _sha512Init = _buildSha512Init();
final List<_U64> _sha512RoundKeys = _buildSha512RoundKeys();

/// Computes the 64-byte FIPS 180-4 SHA-512 digest of [data].
Uint8List sha512(Uint8List data) {
  final length = data.length;
  // Pad: 0x80, zeroes until (len % 128 == 112), then 128-bit big-endian bit length.
  final rem = (length + 17) % 128;
  final padZeroes = rem == 0 ? 0 : 128 - rem;
  final total = length + 1 + padZeroes + 16;
  final padded = Uint8List(total)
    ..setRange(0, length, data)
    ..[length] = 0x80;

  var bitLen = BigInt.from(length) << 3;
  for (var i = total - 1; i >= total - 16; i--) {
    padded[i] = (bitLen & BigInt.from(0xff)).toInt();
    bitLen >>= 8;
  }

  var h0 = _sha512Init[0];
  var h1 = _sha512Init[1];
  var h2 = _sha512Init[2];
  var h3 = _sha512Init[3];
  var h4 = _sha512Init[4];
  var h5 = _sha512Init[5];
  var h6 = _sha512Init[6];
  var h7 = _sha512Init[7];

  final w = List<_U64>.filled(80, _U64.zero);
  final view = ByteData.sublistView(padded);

  for (var offset = 0; offset < total; offset += 128) {
    for (var i = 0; i < 16; i++) {
      w[i] = _U64(
        view.getUint32(offset + i * 8),
        view.getUint32(offset + i * 8 + 4),
      );
    }
    for (var i = 16; i < 80; i++) {
      final s0 = w[i - 15].rotr(1) ^ w[i - 15].rotr(8) ^ w[i - 15].shr(7);
      final s1 = w[i - 2].rotr(19) ^ w[i - 2].rotr(61) ^ w[i - 2].shr(6);
      w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }

    var a = h0;
    var b = h1;
    var c = h2;
    var d = h3;
    var e = h4;
    var f = h5;
    var g = h6;
    var h = h7;

    for (var i = 0; i < 80; i++) {
      final sum1 = e.rotr(14) ^ e.rotr(18) ^ e.rotr(41);
      final ch = (e & f) ^ (e.not() & g);
      final temp1 = h + sum1 + ch + _sha512RoundKeys[i] + w[i];
      final sum0 = a.rotr(28) ^ a.rotr(34) ^ a.rotr(39);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = sum0 + maj;

      h = g;
      g = f;
      f = e;
      e = d + temp1;
      d = c;
      c = b;
      b = a;
      a = temp1 + temp2;
    }

    h0 = h0 + a;
    h1 = h1 + b;
    h2 = h2 + c;
    h3 = h3 + d;
    h4 = h4 + e;
    h5 = h5 + f;
    h6 = h6 + g;
    h7 = h7 + h;
  }

  final digest = Uint8List(64);
  final out = ByteData.sublistView(digest);
  final words = [h0, h1, h2, h3, h4, h5, h6, h7];
  for (var i = 0; i < 8; i++) {
    out.setUint32(i * 8, words[i].hi);
    out.setUint32(i * 8 + 4, words[i].lo);
  }
  return digest;
}

List<int> _firstPrimes(int count) {
  final primes = <int>[];
  var candidate = 2;
  while (primes.length < count) {
    var prime = true;
    for (final p in primes) {
      if (p * p > candidate) break;
      if (candidate % p == 0) {
        prime = false;
        break;
      }
    }
    if (prime) primes.add(candidate);
    candidate++;
  }
  return primes;
}

BigInt _intRoot(BigInt value, int degree) {
  var low = BigInt.zero;
  var high = BigInt.one << ((value.bitLength + degree - 1) ~/ degree + 1);
  while (low + BigInt.one < high) {
    final mid = (low + high) >> 1;
    if (mid.pow(degree) <= value) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return low;
}

final BigInt _mask64 = (BigInt.one << 64) - BigInt.one;

_U64 _fractionalRoot64(int prime, int degree) {
  final scaled = BigInt.from(prime) << (64 * degree);
  final frac = _intRoot(scaled, degree) & _mask64;
  return _U64((frac >> 32).toInt(), (frac & BigInt.from(0xffffffff)).toInt());
}

List<_U64> _buildSha512Init() => [
  for (final p in _firstPrimes(8)) _fractionalRoot64(p, 2),
];

List<_U64> _buildSha512RoundKeys() => [
  for (final p in _firstPrimes(80)) _fractionalRoot64(p, 3),
];

class _U64 {
  const _U64(this.hi, this.lo);

  static const _U64 zero = _U64(0, 0);
  static const int _m32 = 0xffffffff;

  final int hi;
  final int lo;

  _U64 operator +(_U64 other) {
    final sumLo = lo + other.lo;
    final carry = sumLo >>> 32;
    return _U64((hi + other.hi + carry) & _m32, sumLo & _m32);
  }

  _U64 operator ^(_U64 other) => _U64(hi ^ other.hi, lo ^ other.lo);
  _U64 operator &(_U64 other) => _U64(hi & other.hi, lo & other.lo);
  _U64 not() => _U64((~hi) & _m32, (~lo) & _m32);

  _U64 shr(int bits) {
    if (bits < 32) {
      return _U64(hi >>> bits, ((lo >>> bits) | (hi << (32 - bits))) & _m32);
    }
    return _U64(0, hi >>> (bits - 32));
  }

  _U64 rotr(int bits) {
    if (bits == 32) return _U64(lo, hi);
    if (bits < 32) {
      return _U64(
        ((hi >>> bits) | (lo << (32 - bits))) & _m32,
        ((lo >>> bits) | (hi << (32 - bits))) & _m32,
      );
    }
    final k = bits - 32;
    return _U64(
      ((lo >>> k) | (hi << (32 - k))) & _m32,
      ((hi >>> k) | (lo << (32 - k))) & _m32,
    );
  }
}
