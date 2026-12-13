/// [download] is the APK on Android and the release page elsewhere.
typedef AppRelease = ({String version, Uri download});

typedef UpdateSettings = ({bool checkOnStart, DateTime? lastCheck});

abstract interface class ReleaseSource {
  /// Null while nothing has been released.
  Future<AppRelease?> latest();
}

abstract interface class UpdateSettingsStore {
  Future<UpdateSettings> load();

  Future<void> save(UpdateSettings settings);
}

/// Compares `major.minor.patch`, ignoring a leading `v` and any `+build` or `-pre` suffix.
bool isNewerVersion(String candidate, String current) {
  List<int> parts(String version) {
    final core = version.replaceFirst(RegExp('^v'), '').split(RegExp('[+-]')).first.split('.');
    return [for (var i = 0; i < 3; i++) i < core.length ? int.tryParse(core[i]) ?? 0 : 0];
  }

  final (a, b) = (parts(candidate), parts(current));
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}
