import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _import = RegExp(r'''^import\s+['"]([^'"]+)['"]''', multiLine: true);
const _layers = ['domain', 'application', 'infrastructure', 'presentation'];

const _forbiddenLayers = {
  'domain': {'application', 'infrastructure', 'presentation'},
  'application': {'infrastructure', 'presentation'},
  'infrastructure': {'application', 'presentation'},
  'presentation': {'infrastructure'},
};

({String feature, String layer})? _locate(String path) {
  final parts = path.split('/');
  final i = parts.indexOf('features');
  if (i < 0 || i + 2 >= parts.length || !_layers.contains(parts[i + 2])) return null;
  return (feature: parts[i + 1], layer: parts[i + 2]);
}

void main() {
  test('layers only depend inward and features only use other features through domain or application', () {
    final violations = <String>[];
    final files = Directory('lib/features')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.freezed.dart') && !f.path.endsWith('.g.dart'));

    for (final file in files) {
      final source = _locate(file.path)!;
      for (final match in _import.allMatches(file.readAsStringSync())) {
        final uri = match.group(1)!;
        if (source.layer == 'domain' && (uri.startsWith('package:flutter/') || uri == 'dart:io')) {
          violations.add('${file.path}: domain imports $uri');
        }
        final targetPath = uri.startsWith('package:shelly/')
            ? 'lib/${uri.substring('package:shelly/'.length)}'
            : uri.contains(':')
                ? null
                : file.parent.uri.resolve(uri).path;
        final target = targetPath == null ? null : _locate(targetPath);
        if (target == null) continue;
        final sameFeature = target.feature == source.feature;
        final allowed = sameFeature
            ? !_forbiddenLayers[source.layer]!.contains(target.layer)
            : target.layer == 'domain' || target.layer == 'application';
        if (!allowed) violations.add('${file.path}: imports ${target.feature}/${target.layer}');
      }
    }

    expect(violations, isEmpty);
  });
}
