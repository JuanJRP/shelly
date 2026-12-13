import 'package:url_launcher/url_launcher.dart';

import '../domain/updates.dart';

/// Desktop builds are not installed in place: this opens the release page to download it.
class ReleasePageInstaller implements UpdateInstaller {
  const ReleasePageInstaller();

  @override
  Future<bool> install(AppRelease release, {required void Function(double progress) onProgress}) async {
    await launchUrl(release.download, mode: LaunchMode.externalApplication);
    return true;
  }
}
