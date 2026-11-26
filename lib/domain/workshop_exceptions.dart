/// Structured domain exceptions so UI and tests can handle errors explicitly.
sealed class WorkshopException implements Exception {
  const WorkshopException(this.message, {this.field});

  final String message;
  final String? field;

  @override
  String toString() => field == null ? message : '$field: $message';
}

/// Thrown when user input violates format, bounds, or monetary rules.
final class ValidationException extends WorkshopException {
  const ValidationException(super.message, {super.field});
}

/// Thrown when an operation breaks stock, uniqueness, or state-machine invariants.
final class ConflictException extends WorkshopException {
  const ConflictException(super.message, {super.field});
}

/// Thrown when an admin-only operation is invoked while locked or PIN fails.
final class AuthException extends WorkshopException {
  const AuthException(super.message, {super.field});
}
