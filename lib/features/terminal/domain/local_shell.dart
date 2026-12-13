import '../../../core/result.dart';
import '../../connection/domain/services/ssh_connector.dart';

/// The session id's host for a shell on this device; real hosts have generated ids, so it cannot clash.
const localShellHostId = 'local';

abstract interface class LocalShell {
  /// The device's own shell in a pseudo-terminal, started in the app's private folder.
  Future<Result<ShellSession>> start({required int columns, required int rows});
}
