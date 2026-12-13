/// [download] is the APK on Android and the release page elsewhere.
typedef AppRelease = ({String version, Uri download});

typedef UpdateSettings = ({bool checkOnStart, DateTime? lastCheck});

abstract interface class ReleaseSource {
  /// Null while nothing has been released.
  Future<AppRelease?> latest();
}

abstract interface class UpdateInstaller {
  /// Downloads [release] and opens the system installer, reporting progress from 0 to 1. Returns false
  /// when Android first needs permission to install apps from Shelly; its settings screen is then open.
  Future<bool> install(AppRelease release, {required void Function(double progress) onProgress});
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
