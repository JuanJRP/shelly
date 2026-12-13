import '../../../core/result.dart';
import 'host_imports.dart';

typedef CloudField = ({String key, String label, bool secret, bool optional});

/// Credentials are asked for at import time and never saved.
enum CloudProvider {
  digitalOcean('DigitalOcean', [
    (key: 'token', label: 'Token de API (solo lectura basta)', secret: true, optional: false),
  ]),
  aws('AWS EC2', [
    (key: 'accessKey', label: 'Access key ID', secret: false, optional: false),
    (key: 'secretKey', label: 'Secret access key', secret: true, optional: false),
    (key: 'region', label: 'Región, como eu-west-1', secret: false, optional: false),
    (key: 'sessionToken', label: 'Session token (opcional)', secret: true, optional: true),
  ]),
  azure('Azure', [
    (key: 'tenant', label: 'Tenant ID', secret: false, optional: false),
    (key: 'clientId', label: 'Client ID del service principal', secret: false, optional: false),
    (key: 'clientSecret', label: 'Client secret', secret: true, optional: false),
    (key: 'subscription', label: 'Subscription ID', secret: false, optional: false),
  ]);

  const CloudProvider(this.label, this.fields);

  final String label;
  final List<CloudField> fields;
}

abstract interface class CloudInventory {
  Future<Result<List<ImportedHost>>> list(CloudProvider provider, Map<String, String> credentials);
}

/// Droplets with a public IPv4; DigitalOcean images log in as root.
List<ImportedHost> digitalOceanHosts(Map<String, Object?> page) => [
  for (final droplet in (page['droplets'] as List<Object?>? ?? const []).cast<Map<String, Object?>>())
    if (_publicV4(droplet) case final address?)
      (alias: droplet['name']! as String, address: address, port: 22, username: 'root'),
];

String? _publicV4(Map<String, Object?> droplet) {
  final networks = (droplet['networks'] as Map<String, Object?>?)?['v4'] as List<Object?>? ?? const [];
  for (final network in networks.cast<Map<String, Object?>>()) {
    if (network['type'] == 'public') return network['ip_address'] as String?;
  }
  return null;
}

/// A DescribeInstances response: each instance by its Name tag, at its public address or else its private one.
List<ImportedHost> ec2Hosts(String xml) {
  String? first(String block, String tag) => RegExp('<$tag>([^<]*)</$tag>').firstMatch(block)?[1];
  final starts = RegExp('<instanceId>').allMatches(xml).map((m) => m.start).toList();
  return [
    for (final (i, start) in starts.indexed)
      if (xml.substring(start, i + 1 < starts.length ? starts[i + 1] : xml.length) case final block)
        if (first(block, 'ipAddress') ?? first(block, 'privateIpAddress') case final address?)
          (
            alias:
                RegExp(r'<key>Name</key>\s*<value>([^<]*)</value>').firstMatch(block)?[1] ??
                first(block, 'instanceId')!,
            address: address,
            port: 22,
            username: null,
          ),
  ];
}

/// Joins virtual machines to their network interfaces and public IPs, as the Azure API keeps them apart.
List<ImportedHost> azureHosts(
  List<Map<String, Object?>> machines,
  List<Map<String, Object?>> interfaces,
  List<Map<String, Object?>> publicIps,
) {
  Map<String, Object?> props(Map<String, Object?> resource) =>
      resource['properties'] as Map<String, Object?>? ?? const {};
  String id(Object? value) => (value as String? ?? '').toLowerCase();
  final ipById = {for (final ip in publicIps) id(ip['id']): props(ip)['ipAddress'] as String?};
  final addressByInterface = <String, String>{};
  for (final interface in interfaces) {
    String? public, private;
    for (final config
        in (props(interface)['ipConfigurations'] as List<Object?>? ?? const []).cast<Map<String, Object?>>()) {
      final configProps = props(config);
      public ??= ipById[id((configProps['publicIPAddress'] as Map<String, Object?>?)?['id'])];
      private ??= configProps['privateIPAddress'] as String?;
    }
    if (public ?? private case final address?) addressByInterface[id(interface['id'])] = address;
  }
  return [
    for (final machine in machines)
      if ([
            for (final nic
                in ((props(machine)['networkProfile'] as Map<String, Object?>?)?['networkInterfaces']
                            as List<Object?>? ??
                        const [])
                    .cast<Map<String, Object?>>())
              ?addressByInterface[id(nic['id'])],
          ].firstOrNull
          case final address?)
        (
          alias: machine['name']! as String,
          address: address,
          port: 22,
          username: (props(machine)['osProfile'] as Map<String, Object?>?)?['adminUsername'] as String?,
        ),
  ];
}
