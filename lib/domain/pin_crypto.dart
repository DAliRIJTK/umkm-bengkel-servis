import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:umkm_app/domain/workshop_exceptions.dart';

/// Pure Dart PBKDF2-HMAC-SHA256 PIN hashing, constant-time verification,
/// and brute-force rate limiting (zero external crypto dependencies).
class PinCrypto {
  static final RegExp _pinPattern = RegExp(r'^[0-9]{4,8}$');
  static final Random _secureRandom = Random.secure();

  static void validatePinFormat(String pin) {
    if (!_pinPattern.hasMatch(pin)) {
      throw const ValidationException(
        'PIN harus berupa 4 sampai 8 digit angka tanpa spasi.',
        field: 'pin',
      );
    }
  }

  static String generateSaltHex([int byteLength = 16]) {
    final bytes = List<int>.generate(
      byteLength,
      (_) => _secureRandom.nextInt(256),
    );
    return _bytesToHex(bytes);
  }

  static String hashPin(String pin, String saltHex, {int iterations = 10000}) {
    validatePinFormat(pin);
    final passwordBytes = Uint8List.fromList(utf8.encode(pin));
    final saltBytes = _hexToBytes(saltHex);
    final derived = _pbkdf2HmacSha256(passwordBytes, saltBytes, iterations, 32);
    return _bytesToHex(derived);
  }

  static bool verifyPin(
    String pin,
    String saltHex,
    String expectedHashHex, {
    int iterations = 10000,
  }) {
    if (!_pinPattern.hasMatch(pin) ||
        saltHex.isEmpty ||
        saltHex.length.isOdd ||
        expectedHashHex.isEmpty) {
      return false;
    }
    try {
      final candidate = hashPin(pin, saltHex, iterations: iterations);
      return constantTimeEquals(candidate, expectedHashHex);
    } on FormatException {
      return false;
    }
  }

  static bool constantTimeEquals(String a, String b) {
    final maxLen = a.length > b.length ? a.length : b.length;
    var diff = a.length ^ b.length;
    for (var i = 0; i < maxLen; i++) {
      final ca = i < a.length ? a.codeUnitAt(i) : 0;
      final cb = i < b.length ? b.codeUnitAt(i) : 0;
      diff |= ca ^ cb;
    }
    return diff == 0;
  }

  static Uint8List _pbkdf2HmacSha256(
    Uint8List password,
    Uint8List salt,
    int iterations,
    int keyLength,
  ) {
    const hashLen = 32;
    final blocks = (keyLength + hashLen - 1) ~/ hashLen;
    final out = Uint8List(blocks * hashLen);

    for (var blockIndex = 1; blockIndex <= blocks; blockIndex++) {
      final blockInput = Uint8List(salt.length + 4)
        ..setAll(0, salt)
        ..[salt.length] = (blockIndex >> 24) & 0xff
        ..[salt.length + 1] = (blockIndex >> 16) & 0xff
        ..[salt.length + 2] = (blockIndex >> 8) & 0xff
        ..[salt.length + 3] = blockIndex & 0xff;

      var u = _hmacSha256(password, blockInput);
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iterations; i++) {
        u = _hmacSha256(password, u);
        for (var j = 0; j < hashLen; j++) {
          t[j] ^= u[j];
        }
      }
      out.setAll((blockIndex - 1) * hashLen, t);
    }
    return Uint8List.sublistView(out, 0, keyLength);
  }

  static Uint8List _hmacSha256(Uint8List key, Uint8List data) {
    const blockSize = 64;
    final normalizedKey = Uint8List(blockSize);
    if (key.length > blockSize) {
      normalizedKey.setAll(0, _sha256(key));
    } else {
      normalizedKey.setAll(0, key);
    }

    final iPad = Uint8List(blockSize + data.length);
    final oPad = Uint8List(blockSize + 32);
    for (var i = 0; i < blockSize; i++) {
      iPad[i] = normalizedKey[i] ^ 0x36;
      oPad[i] = normalizedKey[i] ^ 0x5c;
    }
    iPad.setAll(blockSize, data);
    final innerHash = _sha256(iPad);
    oPad.setAll(blockSize, innerHash);
    return _sha256(oPad);
  }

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

  static Uint8List _sha256(Uint8List data) {
    final bitLen = data.length * 8;
    final paddedLen = ((data.length + 9 + 63) ~/ 64) * 64;
    final padded = Uint8List(paddedLen)..setAll(0, data);
    padded[data.length] = 0x80;

    final bd = ByteData.sublistView(padded);
    bd.setUint32(paddedLen - 8, (bitLen ~/ 0x100000000) & 0xffffffff);
    bd.setUint32(paddedLen - 4, bitLen & 0xffffffff);

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = Uint32List(64);
    for (var offset = 0; offset < paddedLen; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = bd.getUint32(offset + i * 4);
      }
      for (var i = 16; i < 64; i++) {
        final s0 =
            _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final s1 =
            _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xffffffff) & g);
        final temp1 = (h + s1 + ch + _k[i] + w[i]) & 0xffffffff;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    final digest = Uint8List(32);
    final outBd = ByteData.sublistView(digest);
    outBd.setUint32(0, h0);
    outBd.setUint32(4, h1);
    outBd.setUint32(8, h2);
    outBd.setUint32(12, h3);
    outBd.setUint32(16, h4);
    outBd.setUint32(20, h5);
    outBd.setUint32(24, h6);
    outBd.setUint32(28, h7);
    return digest;
  }

  static int _rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & 0xffffffff;

  static String _bytesToHex(List<int> bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      buf.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }

  static Uint8List _hexToBytes(String hex) {
    if (hex.length.isOdd) {
      throw const FormatException('Hex string length must be even.');
    }
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      result[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return result;
  }
}

/// Guards Admin PIN entry against brute-force attempts with temporary cooldown.
class PinRateLimiter {
  PinRateLimiter({
    this.maxAttempts = 5,
    this.lockDuration = const Duration(seconds: 30),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final int maxAttempts;
  final Duration lockDuration;
  final DateTime Function() _clock;

  int _failures = 0;
  DateTime? _lockedUntil;

  void _clearIfExpired() {
    final until = _lockedUntil;
    if (until != null && !_clock().isBefore(until)) {
      _failures = 0;
      _lockedUntil = null;
    }
  }

  bool get isLocked {
    _clearIfExpired();
    return _lockedUntil != null;
  }

  int get remainingSeconds {
    _clearIfExpired();
    final until = _lockedUntil;
    if (until == null) return 0;
    final diffMs = until.difference(_clock()).inMilliseconds;
    return diffMs <= 0 ? 0 : (diffMs + 999) ~/ 1000;
  }

  int get attemptsRemaining {
    _clearIfExpired();
    final left = maxAttempts - _failures;
    return left < 0 ? 0 : left;
  }

  void recordFailure() {
    _clearIfExpired();
    _failures += 1;
    if (_failures >= maxAttempts) {
      _lockedUntil = _clock().add(lockDuration);
    }
  }

  void reset() {
    _failures = 0;
    _lockedUntil = null;
  }
}
