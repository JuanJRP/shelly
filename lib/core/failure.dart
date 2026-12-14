import 'i18n.dart';

sealed class Failure {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {this.field});

  final String? field;
}

final class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

final class ConnectionFailure extends Failure {
  const ConnectionFailure(super.message);
}

/// The user backed out of a prompt; callers close quietly instead of showing an error.
final class CancelledFailure extends Failure {
  const CancelledFailure() : super('Cancelled by the user');
}

/// The synced file was re-encrypted with another master password on a different device.
final class PasswordChangedFailure extends Failure {
  PasswordChangedFailure() : super(tr('La contraseña maestra cambió en otro dispositivo'));
}

/// The remote moved on between reading and writing; reading again and merging fixes it.
final class RemoteChangedFailure extends Failure {
  RemoteChangedFailure() : super(tr('El remoto cambió mientras se sincronizaba'));
}
