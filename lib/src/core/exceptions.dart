/// Base class for errors the app knows how to explain to the user.
sealed class BriskException implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A referenced entity does not exist (deleted elsewhere, wrong id).
final class NotFoundException extends BriskException {
  const new(super.message);
}

/// Input broke a domain rule (empty name, interval out of range).
final class ValidationException extends BriskException {
  const new(super.message);
}

/// The backend refused or failed the operation.
final class StorageException extends BriskException {
  const new(super.message, {this.cause});

  final Object? cause;
}
