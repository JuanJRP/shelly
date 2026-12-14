import 'dart:convert';
import 'dart:typed_data';
import '../../../core/i18n.dart';

typedef CertificateInfo = ({List<String> principals, DateTime? validUntil});

/// Reads an OpenSSH user certificate (`PROTOCOL.certkeys`) for the key whose `authorized_keys` line is
/// [publicKey]. Returns null when [text] is not a user certificate for that key.
CertificateInfo? readCertificate(String publicKey, String text) {
  final keyFields = publicKey.trim().split(RegExp(r'\s+'));
  final certFields = text.trim().split(RegExp(r'\s+'));
  if (keyFields.length < 2 || certFields.length < 2) return null;
  try {
    final key = _Reader(base64.decode(keyFields[1]));
    final keyType = key.string();
    final keyBody = key.rest();
    final cert = _Reader(base64.decode(certFields[1]));
    if (utf8.decode(cert.string()) case final type
        when type != certFields[0] || type != '${utf8.decode(keyType)}-cert-v01@openssh.com') {
      return null;
    }
    cert.string(); // nonce
    final certified = cert.bytes(keyBody.length);
    for (var i = 0; i < keyBody.length; i++) {
      if (certified[i] != keyBody[i]) return null;
    }
    cert.bytes(8); // serial
    if (cert.uint32() != 1) return null; // a host certificate
    cert.string(); // key id
    final principals = _Reader(cert.string());
    final names = <String>[];
    while (!principals.done) {
      names.add(utf8.decode(principals.string()));
    }
    cert.uint64(); // valid after
    final before = cert.uint64();
    return (
      principals: names,
      // 2^64-1 means forever; it reads back as -1 in a Dart int.
      validUntil: before < 0 ? null : DateTime.fromMillisecondsSinceEpoch(before * 1000, isUtc: true),
    );
  } on FormatException {
    return null;
  } on RangeError {
    return null;
  }
}

class _Reader {
  _Reader(List<int> data) : _data = Uint8List.fromList(data);

  final Uint8List _data;
  var _at = 0;

  bool get done => _at >= _data.length;

  Uint8List bytes(int length) {
    RangeError.checkValueInInterval(_at + length, _at, _data.length);
    return Uint8List.sublistView(_data, _at, _at += length);
  }

  int uint32() => ByteData.sublistView(bytes(4)).getUint32(0);

  int uint64() => ByteData.sublistView(bytes(8)).getInt64(0);

  Uint8List string() => bytes(uint32());

  Uint8List rest() => bytes(_data.length - _at);
}

/// One line for the key list: who the certificate lets in and until when.
String certificateSummary(String publicKey, String certificate) {
  final info = readCertificate(publicKey, certificate);
  if (info == null) return tr('certificado no válido');
  final who = info.principals.isEmpty ? tr('cualquier usuario') : info.principals.join(', ');
  final until = info.validUntil;
  if (until == null) return tr('certificado para {0}', [who]);
  if (until.isBefore(DateTime.now())) return tr('certificado caducado');
  final local = until.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return tr('certificado para {0} hasta {1}-{2}-{3}', [who, local.year, two(local.month), two(local.day)]);
}
