import 'dart:async';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../connection/domain/entities/port_forward_rule.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../../../core/i18n.dart';

/// A serial line as a session: bytes in and out, no window size and nothing to forward.
class StreamShellSession implements ShellSession {
  StreamShellSession(Stream<List<int>> input, this._write, this._close) {
    _subscription = input.listen(_output.add, onError: (_) => close(), onDone: close);
  }

  final void Function(List<int> data) _write;
  final Future<void> Function() _close;
  final _output = StreamController<List<int>>();
  final _done = Completer<void>();
  late final StreamSubscription<List<int>> _subscription;

  @override
  Stream<List<int>> get output => _output.stream;

  @override
  Future<void> get done => _done.future;

  /// A serial line has no exit status; it only ends when the adapter is unplugged or closed.
  @override
  int? get exitCode => null;

  @override
  void write(List<int> data) {
    if (!_done.isCompleted) _write(data);
  }

  @override
  void resize(int columns, int rows) {}

  @override
  Future<Result<void>> startForward(PortForwardRule rule) async =>
      Err(ConnectionFailure(tr('Una conexión serial no tiene port forwarding')));

  @override
  Future<Duration?> ping() async => null;

  @override
  void close() {
    if (_done.isCompleted) return;
    _done.complete();
    unawaited(_subscription.cancel());
    unawaited(_output.close());
    unawaited(_close().catchError((_) {}));
  }
}
