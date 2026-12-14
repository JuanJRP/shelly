import 'dart:typed_data';

import 'package:usb_serial/usb_serial.dart';

import '../../../../core/failure.dart';
import '../../../../core/result.dart';
import '../../../connection/domain/services/ssh_connector.dart';
import '../../domain/serial.dart';
import 'stream_shell_session.dart';
import '../../../../core/i18n.dart';

/// Android, through USB host mode; covers CDC-ACM, FTDI, CP210x, CH34x and PL2303 adapters.
class UsbSerialPorts implements SerialPorts {
  const UsbSerialPorts();

  @override
  Future<List<SerialDevice>> list() async => [
    for (final device in await UsbSerial.listDevices())
      (id: '${device.deviceId}', name: device.productName ?? device.manufacturerName ?? device.deviceName),
  ];

  @override
  Future<Result<ShellSession>> open(String deviceId, int baud) async {
    final device = (await UsbSerial.listDevices()).where((d) => '${d.deviceId}' == deviceId).firstOrNull;
    if (device == null) return Err(ConnectionFailure(tr('El adaptador USB ya no está conectado')));
    // Android asks for permission to use the device here.
    final port = await device.create();
    if (port == null || !await port.open()) {
      return Err(ConnectionFailure(tr('No se pudo abrir el adaptador: sin permiso o no es compatible')));
    }
    await port.setDTR(true);
    await port.setRTS(true);
    await port.setPortParameters(baud, UsbPort.DATABITS_8, UsbPort.STOPBITS_1, UsbPort.PARITY_NONE);
    return Ok(StreamShellSession(port.inputStream!, (data) => port.write(Uint8List.fromList(data)), port.close));
  }
}
