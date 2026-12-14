import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_pty/flutter_pty.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/failure.dart';
import '../../../core/result.dart';
import '../../connection/domain/entities/port_forward_rule.dart';
import '../../connection/domain/services/ssh_connector.dart';
import '../domain/local_shell.dart';
import '../../../core/i18n.dart';

class PtyLocalShell implements LocalShell {
  const PtyLocalShell();

  @override
  Future<Result<ShellSession>> start({required int columns, required int rows}) async {
    final home = (await getApplicationSupportDirectory()).path;
    final shell = Platform.isAndroid ? '/system/bin/sh' : Platform.environment['SHELL'] ?? '/bin/sh';
    try {
      final pty = Pty.start(
        shell,
        arguments: Platform.isAndroid ? const [] : const ['-l'],
        workingDirectory: Platform.isAndroid ? home : Platform.environment['HOME'] ?? home,
        environment: {if (Platform.isAndroid) 'HOME': home},
        columns: columns,
        rows: rows,
      );
      return Ok(_PtySession(pty));
    } on Object catch (e) {
      return Err(ConnectionFailure(tr('No se pudo abrir la shell local ({0})', [e])));
    }
  }
}

class _PtySession implements ShellSession {
  _PtySession(this._pty) {
    unawaited(
      _pty.exitCode.then((code) {
        _exitCode = code;
        if (!_done.isCompleted) _done.complete();
      }),
    );
  }

  final Pty _pty;
  final _done = Completer<void>();
  int? _exitCode;

  @override
  Stream<List<int>> get output => _pty.output;

  @override
  Future<void> get done => _done.future;

  @override
  int? get exitCode => _exitCode;

  @override
  void write(List<int> data) => _pty.write(Uint8List.fromList(data));

  @override
  void resize(int columns, int rows) => _pty.resize(rows, columns);

  @override
  Future<Result<void>> startForward(PortForwardRule rule) async =>
      Err(ConnectionFailure(tr('La shell local no reenvía puertos')));

  @override
  Future<Duration?> ping() async => null;

  @override
  void close() {
    _pty.kill();
    // A killed shell still reports its exit code; this covers one that ignored the signal.
    _exitCode ??= 0;
    if (!_done.isCompleted) _done.complete();
  }
}
