import 'package:umkm_app/domain/workshop_exceptions.dart';

class WorkshopValidators {
  static final RegExp _idPlatePattern = RegExp(
    r'^([A-Z]{1,2})\s*(\d{1,4})\s*([A-Z]{0,3})$',
  );
  static final RegExp _skuPattern = RegExp(r'^[A-Z0-9_-]{3,32}$');
  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');

  static String normalizePlate(String raw) {
    final cleaned = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) {
      throw const ValidationException(
        'Plat nomor wajib diisi.',
        field: 'plateNumber',
      );
    }
    final match = _idPlatePattern.firstMatch(cleaned);
    if (match == null) {
      throw const ValidationException(
        'Format plat nomor tidak valid (contoh: B 4821 KLM).',
        field: 'plateNumber',
      );
    }
    final region = match.group(1)!;
    final digits = match.group(2)!;
    final suffix = match.group(3)!;
    final normalized = suffix.isEmpty ? '$region $digits' : '$region $digits $suffix';
    if (normalized.replaceAll(' ', '').length < 4) {
      throw const ValidationException(
        'Plat nomor minimal 4 karakter alfanumerik.',
        field: 'plateNumber',
      );
    }
    return normalized;
  }

  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9 || digits.length > 15) {
      throw const ValidationException(
        'Nomor HP pelanggan harus 9 sampai 15 digit angka.',
        field: 'customerPhone',
      );
    }
    return digits;
  }

  static String normalizeSku(String raw) {
    final normalized = raw.trim().toUpperCase();
    if (!_skuPattern.hasMatch(normalized)) {
      throw const ValidationException(
        'SKU harus 3–32 karakter huruf, angka, tanda hubung, atau garis bawah.',
        field: 'sku',
      );
    }
    return normalized;
  }

  static String requireNonBlank(
    String raw,
    String label, {
    String? field,
    int maxLength = 160,
  }) {
    final cleaned = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) {
      throw ValidationException('$label wajib diisi.', field: field);
    }
    if (cleaned.length > maxLength) {
      throw ValidationException(
        '$label maksimal $maxLength karakter.',
        field: field,
      );
    }
    return cleaned;
  }

  static const int maxSqlInt32 = 2147483647;

  static int requirePositiveInt(int value, String label, {String? field}) {
    if (value <= 0) {
      throw ValidationException('$label harus lebih dari 0.', field: field);
    }
    if (value > maxSqlInt32) {
      throw ValidationException(
        '$label melebihi batas maksimum sistem.',
        field: field,
      );
    }
    return value;
  }

  static int requireNonNegativeInt(int value, String label, {String? field}) {
    if (value < 0) {
      throw ValidationException('$label tidak boleh negatif.', field: field);
    }
    if (value > maxSqlInt32) {
      throw ValidationException(
        '$label melebihi batas maksimum sistem.',
        field: field,
      );
    }
    return value;
  }

  static String sanitizeReceiptText(String raw, {int? maxLength}) {
    final cleaned = raw
        .replaceAll(_controlChars, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (maxLength != null && cleaned.length > maxLength) {
      throw ValidationException(
        'Teks maksimal $maxLength karakter.',
      );
    }
    return cleaned;
  }
}
