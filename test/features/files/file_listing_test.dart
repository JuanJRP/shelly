import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/files/domain/file_listing.dart';

typedef _Entry = ({String name, bool isDirectory, int size, DateTime? modified});

FileFields _fields(_Entry e) => (name: e.name, isDirectory: e.isDirectory, size: e.size, modified: e.modified);

void main() {
  final entries = <_Entry>[
    (name: 'b.txt', isDirectory: false, size: 300, modified: DateTime(2026, 3, 1)),
    (name: '.env', isDirectory: false, size: 10, modified: DateTime(2026, 5, 1)),
    (name: 'logs', isDirectory: true, size: 0, modified: DateTime(2025, 1, 1)),
    (name: 'A.tar.gz', isDirectory: false, size: 9000, modified: null),
    (name: '.cache', isDirectory: true, size: 0, modified: DateTime(2026, 6, 1)),
  ];
  List<String> names(FileSort sort, {bool hidden = false, String query = ''}) => [
    for (final e in arrangeEntries(entries, sort: sort, showHidden: hidden, query: query, fields: _fields)) e.name,
  ];

  test('folders first, then the chosen order', () {
    expect(names(FileSort.name), ['logs', 'A.tar.gz', 'b.txt']);
    expect(names(FileSort.name, hidden: true), ['.cache', 'logs', '.env', 'A.tar.gz', 'b.txt']);
    expect(names(FileSort.modified, hidden: true), ['.cache', 'logs', '.env', 'b.txt', 'A.tar.gz']);
    expect(names(FileSort.size), ['logs', 'A.tar.gz', 'b.txt']);
    expect(names(FileSort.kind), ['logs', 'A.tar.gz', 'b.txt']);
  });

  test('search keeps what contains the text, hidden or not as chosen', () {
    expect(names(FileSort.name, query: 'TXT'), ['b.txt']);
    expect(names(FileSort.name, query: 'e'), isEmpty);
    expect(names(FileSort.name, query: 'e', hidden: true), ['.cache', '.env']);
  });

  test('the path splits into places to go back to', () {
    expect(breadcrumbs('/home/juan/app'), [
      (name: '/', path: '/'),
      (name: 'home', path: '/home'),
      (name: 'juan', path: '/home/juan'),
      (name: 'app', path: '/home/juan/app'),
    ]);
    expect(breadcrumbs('/'), [(name: '/', path: '/')]);
  });

  test('dates are short when recent', () {
    final now = DateTime(2026, 12, 13, 18);
    expect(formatModified(DateTime(2026, 12, 13, 9, 5), now), '09:05');
    expect(formatModified(DateTime(2026, 3, 1), now), '1 mar');
    expect(formatModified(DateTime(2024, 11, 30), now), '30 nov 2024');
  });

  test('a path typed by hand is cleaned up', () {
    expect(normalizeRemotePath(' /srv//app/ ', home: '/home/juan'), '/srv/app');
    expect(normalizeRemotePath('~/logs', home: '/home/juan'), '/home/juan/logs');
    expect(normalizeRemotePath('~', home: '/home/juan'), '/home/juan');
    expect(normalizeRemotePath('relative', home: '/home/juan'), isNull);
  });

  test('the folder goes to the shell quoted, whatever its name', () {
    expect(changeDirectoryCommand('/srv/app'), "cd -- '/srv/app'");
    expect(changeDirectoryCommand("/home/juan/it's here"), "cd -- '/home/juan/it'\\''s here'");
  });
}
