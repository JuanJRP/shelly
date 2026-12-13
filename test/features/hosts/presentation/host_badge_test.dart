import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/hosts/domain/entities/host.dart';
import 'package:shelly/features/hosts/domain/host_system.dart';
import 'package:shelly/features/hosts/domain/value_objects/hostname.dart';
import 'package:shelly/features/hosts/presentation/widgets/host_badge.dart';
import 'package:shelly/features/hosts/presentation/widgets/system_logos.dart';

import '../../../support/memory_vault_store.dart';

void main() {
  final host = Host(id: 'h', alias: 'nas', address: okValue(Hostname.create('nas.lan')));

  Future<void> pump(WidgetTester tester, Host host) => tester.pumpWidget(
    MaterialApp(
      home: HostBadge(host: host, color: Colors.teal),
    ),
  );

  testWidgets('shows the system logo when it is known', (tester) async {
    await pump(tester, host.copyWith(system: 'ubuntu'));

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('na'), findsNothing);
  });

  testWidgets('shows the alias letters without a known system', (tester) async {
    await pump(tester, host);
    expect(find.text('na'), findsOneWidget);

    await pump(tester, host.copyWith(system: 'plan9'));
    expect(find.text('na'), findsOneWidget);
  });

  test('every known system has a color and a logo file', () {
    expect(systemColors.keys.toSet(), knownSystems);
    expect(systemNames.keys.toSet(), knownSystems);
    for (final system in knownSystems) {
      expect(File('assets/os/$system.svg').existsSync(), isTrue, reason: system);
    }
  });

  test('dark brand colors are lightened to show on the dark background', () {
    expect(systemColors['ubuntu'], const Color(0xFFE95420));
    expect(systemColors['macos']!.computeLuminance(), greaterThan(0.5));
    expect(systemColors['centos']!.computeLuminance(), greaterThan(0.1));
  });
}
