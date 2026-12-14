import 'dart:io';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../domain/serial.dart';
import 'stream_shell_session.dart';
import '../../../../core/i18n.dart';

/// Linux and macOS: the adapter's `/dev` node, set up with `stty`.
class TtySerialPorts implements SerialPorts {
  const TtySerialPorts();

  static final _usbNode = RegExp(r'^(ttyUSB\d+|ttyACM\d+|cu\.usb.+)$');

  @override
  Future<List<SerialDevice>> list() async {
    final names = [
      await for (final entity in Directory('/dev').list())
        if (_usbNode.hasMatch(entity.uri.pathSegments.last)) entity.uri.pathSegments.last,
    ]..sort();
    return [for (final name in names) (id: '/dev/$name', name: name)];
  }

  @override
  Future<Result<ShellSession>> open(String deviceId, int baud) async {
    final setup = await Process.run('stty', [
      Platform.isMacOS ? '-f' : '-F',
      deviceId,
      '$baud',
      'raw',
      '-echo',
      'cs8',
      '-parenb',
      '-cstopb',
    ]);
    if (setup.exitCode != 0) {
      final denied = '${setup.stderr}'.contains('ermission');
      return Err(
        ConnectionFailure(
          denied
              ? tr('Sin permiso para {0}: agrega tu usuario al grupo dialout y vuelve a iniciar sesión', [deviceId])
              : tr('No se pudo configurar {0}: {1}', [deviceId, '${setup.stderr}'.trim()]),
        ),
      );
    }
    try {
      final output = await File(deviceId).open(mode: FileMode.writeOnlyAppend);
      return Ok(StreamShellSession(File(deviceId).openRead(), (data) => output.writeFromSync(data), output.close));
    } on FileSystemException catch (e) {
      return Err(ConnectionFailure(tr('No se pudo abrir {0}: {1}', [deviceId, e.osError?.message ?? e.message])));
    }
  }
}
