import '../../../core/result.dart';
import '../../connection/domain/services/ssh_connector.dart';

const serialBaudRates = [9600, 19200, 38400, 57600, 115200, 230400, 460800, 921600];

typedef SerialDevice = ({String id, String name});

/// Session host ids for a serial device read `serial:<baud>:<device id>`; real hosts have generated ids.
String serialHostId(String deviceId, int baud) => 'serial:$baud:$deviceId';

({String deviceId, int baud})? parseSerialHostId(String hostId) {
  final match = RegExp(r'^serial:(\d+):(.+)$').firstMatch(hostId);
  return match == null ? null : (deviceId: match[2]!, baud: int.parse(match[1]!));
}

/// USB serial adapters and consoles: 8 data bits, no parity, one stop bit.
abstract interface class SerialPorts {
  Future<List<SerialDevice>> list();

  Future<Result<ShellSession>> open(String deviceId, int baud);
}
