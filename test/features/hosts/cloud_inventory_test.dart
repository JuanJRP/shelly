import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/hosts/domain/cloud_inventory.dart';
import 'package:shelly/features/hosts/infrastructure/http_cloud_inventory.dart';

void main() {
  test('signs like the AWS Signature Version 4 example (IAM ListUsers)', () {
    final authorization = signV4(
      method: 'GET',
      path: '/',
      query: {'Action': 'ListUsers', 'Version': '2010-05-08'},
      headers: {
        'Host': 'iam.amazonaws.com',
        'Content-Type': 'application/x-www-form-urlencoded; charset=utf-8',
        'X-Amz-Date': amzDate(DateTime.utc(2015, 8, 30, 12, 36)),
      },
      payload: const [],
      accessKey: 'AKIDEXAMPLE',
      secretKey: 'wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY',
      region: 'us-east-1',
      service: 'iam',
    );
    expect(
      authorization,
      'AWS4-HMAC-SHA256 Credential=AKIDEXAMPLE/20150830/us-east-1/iam/aws4_request, '
      'SignedHeaders=content-type;host;x-amz-date, '
      'Signature=5d672d79c15b13162d9279b0855cfba6789a8edb4c82c400e06b5924a6f2b5d7',
    );
  });

  test('DigitalOcean droplets with a public IPv4', () {
    expect(
      digitalOceanHosts({
        'droplets': [
          {
            'name': 'web-1',
            'networks': {
              'v4': [
                {'ip_address': '10.1.0.2', 'type': 'private'},
                {'ip_address': '203.0.113.7', 'type': 'public'},
              ],
            },
          },
          {
            'name': 'internal',
            'networks': {
              'v4': [
                {'ip_address': '10.1.0.3', 'type': 'private'},
              ],
            },
          },
        ],
      }),
      [(alias: 'web-1', address: '203.0.113.7', port: 22, username: 'root')],
    );
  });

  test('EC2 instances by Name tag, public address first', () {
    const xml = '''<DescribeInstancesResponse><reservationSet><item><instancesSet>
<item><instanceId>i-0aaa</instanceId><instanceState><name>running</name></instanceState>
<privateIpAddress>172.31.0.10</privateIpAddress><ipAddress>198.51.100.4</ipAddress>
<tagSet><item><key>Name</key><value>api</value></item></tagSet>
<networkInterfaceSet><item><privateIpAddress>172.31.0.99</privateIpAddress></item></networkInterfaceSet></item>
<item><instanceId>i-0bbb</instanceId><privateIpAddress>172.31.0.11</privateIpAddress></item>
</instancesSet></item></reservationSet></DescribeInstancesResponse>''';
    expect(ec2Hosts(xml), [
      (alias: 'api', address: '198.51.100.4', port: 22, username: null),
      (alias: 'i-0bbb', address: '172.31.0.11', port: 22, username: null),
    ]);
  });

  test('Azure machines joined to their interfaces and public IPs', () {
    const nicId = '/subscriptions/s/resourceGroups/RG/providers/Microsoft.Network/networkInterfaces/vm1-nic';
    const ipId = '/subscriptions/s/resourceGroups/rg/providers/Microsoft.Network/publicIPAddresses/vm1-ip';
    expect(
      azureHosts(
        [
          {
            'name': 'vm1',
            'properties': {
              'osProfile': {'adminUsername': 'azureuser'},
              'networkProfile': {
                'networkInterfaces': [
                  {'id': nicId.toLowerCase()},
                ],
              },
            },
          },
        ],
        [
          {
            'id': nicId,
            'properties': {
              'ipConfigurations': [
                {
                  'properties': {
                    'privateIPAddress': '10.0.0.4',
                    'publicIPAddress': {'id': ipId},
                  },
                },
              ],
            },
          },
        ],
        [
          {
            'id': ipId,
            'properties': {'ipAddress': '20.0.0.9'},
          },
        ],
      ),
      [(alias: 'vm1', address: '20.0.0.9', port: 22, username: 'azureuser')],
    );
  });
}
