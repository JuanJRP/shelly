import '../../../core/i18n.dart';

enum FileSort {
  name('Nombre'),
  modified('Fecha'),
  size('Tamaño'),
  kind('Tipo');

  const FileSort(this._label);

  final String _label;

  String get label => tr(_label);
}

typedef FileFields = ({String name, bool isDirectory, int size, DateTime? modified});

/// Folders always go first. Newest and biggest come first in their orders; names break ties.
List<T> arrangeEntries<T>(
  List<T> entries, {
  required FileSort sort,
  required bool showHidden,
  required String query,
  required FileFields Function(T entry) fields,
}) {
  final needle = query.trim().toLowerCase();
  final kept = [
    for (final entry in entries)
      if ((showHidden || !fields(entry).name.startsWith('.')) &&
          (needle.isEmpty || fields(entry).name.toLowerCase().contains(needle)))
        entry,
  ];
  int byName(FileFields a, FileFields b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
  return kept..sort((x, y) {
    final a = fields(x);
    final b = fields(y);
    if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
    final order = switch (sort) {
      FileSort.name => 0,
      FileSort.modified => (b.modified ?? DateTime(0)).compareTo(a.modified ?? DateTime(0)),
      FileSort.size => b.size.compareTo(a.size),
      FileSort.kind => _extension(a.name).compareTo(_extension(b.name)),
    };
    return order != 0 ? order : byName(a, b);
  });
}

String _extension(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot + 1).toLowerCase();
}

typedef Breadcrumb = ({String name, String path});

List<Breadcrumb> breadcrumbs(String path) {
  final crumbs = <Breadcrumb>[(name: '/', path: '/')];
  var current = '';
  for (final part in path.split('/').where((p) => p.isNotEmpty)) {
    current = '$current/$part';
    crumbs.add((name: part, path: current));
  }
  return crumbs;
}

const _months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

/// The time for today, day and month this year, and the year too before that.
String formatModified(DateTime modified, DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  if (modified.year == now.year && modified.month == now.month && modified.day == now.day) {
    return '${two(modified.hour)}:${two(modified.minute)}';
  }
  final day = '${modified.day} ${tr(_months[modified.month - 1])}';
  return modified.year == now.year ? day : '$day ${modified.year}';
}

/// An absolute path without repeated or trailing slashes, with `~` as [home]; null if it is relative.
String? normalizeRemotePath(String typed, {required String home}) {
  var path = typed.trim();
  if (path == '~' || path.startsWith('~/')) path = '$home${path.substring(1)}';
  if (!path.startsWith('/')) return null;
  final parts = path.split('/').where((p) => p.isNotEmpty);
  return '/${parts.join('/')}';
}

/// `cd` into [path] in a POSIX shell, single-quoted so spaces, `$` and quotes in the name stay literal.
String changeDirectoryCommand(String path) => "cd -- '${path.replaceAll("'", r"'\''")}'";
