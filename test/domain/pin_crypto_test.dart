import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_app/domain/pin_crypto.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';

void main() {
  group('PinCrypto', () {
    test('validates PIN format 4-8 numeric digits', () {
      expect(() => PinCrypto.validatePinFormat('1234'), returnsNormally);
      expect(() => PinCrypto.validatePinFormat('12345678'), returnsNormally);
      expect(
        () => PinCrypto.validatePinFormat('123'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => PinCrypto.validatePinFormat('123456789'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => PinCrypto.validatePinFormat('12ab'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => PinCrypto.validatePinFormat('  1234  '),
        throwsA(isA<ValidationException>()),
      );
    });

    test('PBKDF2 hashes with salt and verifies in constant time', () {
      final saltA = PinCrypto.generateSaltHex();
      final saltB = PinCrypto.generateSaltHex();
      expect(saltA.length, 32);
      expect(saltA, isNot(equals(saltB)));

      final hashA = PinCrypto.hashPin('246810', saltA);
      final hashB = PinCrypto.hashPin('246810', saltB);
      expect(hashA.length, 64);
      expect(hashA, isNot(equals(hashB)));
      expect(PinCrypto.verifyPin('246810', saltA, hashA), isTrue);
      expect(PinCrypto.verifyPin('246811', saltA, hashA), isFalse);
      expect(PinCrypto.constantTimeEquals('abc123', 'abc123'), isTrue);
      expect(PinCrypto.constantTimeEquals('abc123', 'abc124'), isFalse);
      expect(PinCrypto.constantTimeEquals('abc', 'abcd'), isFalse);
    });

    test(
      'rate limiter locks after 5 consecutive failures and resets after cooldown',
      () {
        var now = DateTime(2026, 11, 26, 10, 0, 0);
        final limiter = PinRateLimiter(
          maxAttempts: 5,
          lockDuration: const Duration(seconds: 30),
          clock: () => now,
        );

        expect(limiter.isLocked, isFalse);
        expect(limiter.attemptsRemaining, 5);

        for (var i = 0; i < 4; i++) {
          limiter.recordFailure();
          expect(limiter.isLocked, isFalse);
        }
        expect(limiter.attemptsRemaining, 1);

        limiter.recordFailure();
        expect(limiter.isLocked, isTrue);
        expect(limiter.remainingSeconds, 30);

        now = now.add(const Duration(seconds: 15));
        expect(limiter.isLocked, isTrue);
        expect(limiter.remainingSeconds, 15);

        now = now.add(const Duration(seconds: 16));
        expect(limiter.isLocked, isFalse);
        expect(limiter.attemptsRemaining, 5);

        limiter.recordFailure();
        limiter.reset();
        expect(limiter.attemptsRemaining, 5);
      },
    );
  });
}
