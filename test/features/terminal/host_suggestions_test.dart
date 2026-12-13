import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/core/result.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';
import 'package:shelly/features/hosts/domain/value_objects/port.dart';
import 'package:shelly/features/terminal/domain/host_suggestions.dart';

Host _host(String alias, String address, [String? username]) => Host(
  id: alias,
  alias: alias,
  address: (Hostname.create(address) as Ok<Hostname>).value,
  port: (Port.create(22) as Ok<Port>).value,
  username: username,
);

void main() {
  final hosts = [
    _host('web-prod', '10.0.0.5', 'deploy'),
    _host('nas', '192.168.1.20', 'juan'),
    _host('prod-db', 'db.example.com'),
    _host('backup', 'prod-backup.lan'),
  ];
  List<String> aliases(String typed) => [for (final h in suggestHosts(hosts, typed)) h.alias];

  test('aliases that start with the text first, then the ones that contain it, then address and user', () {
    expect(aliases('prod'), ['prod-db', 'web-prod', 'backup']);
    expect(aliases('NA'), ['nas']);
    expect(aliases('192.168'), ['nas']);
    expect(aliases('deploy'), ['web-prod']);
  });

  test('nothing for an empty field, an exact alias or a full user@host target', () {
    expect(aliases(''), isEmpty);
    expect(aliases('  '), isEmpty);
    expect(aliases('nas'), isEmpty);
    expect(aliases('juan@nas'), ['nas']);
  });
}
