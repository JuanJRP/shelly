import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';

import '../../../support/memory_vault_store.dart';

void main() {
  final host = Host(id: 'h', alias: 'api', address: okValue(Hostname.create('10.0.4.12')));

  test('joins protocol, user and system, skipping what is unknown', () {
    expect(hostSummary(host, username: 'juanjrp', systemName: 'Ubuntu'), 'SSH · juanjrp · Ubuntu');
    expect(hostSummary(host), 'SSH');
    expect(hostSummary(host.copyWith(mosh: true), username: 'root'), 'Mosh · root');
    expect(hostSummary(host.copyWith(protocol: Protocol.telnet)), 'Telnet');
    expect(hostSummary(host, username: 'root', via: 'bastion'), 'SSH · root · vía bastion');
  });
}
