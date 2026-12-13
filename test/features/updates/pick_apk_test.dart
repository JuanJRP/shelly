import 'package:flutter_test/flutter_test.dart';
import 'package:shelly/features/updates/infrastructure/github_release_source.dart';

void main() {
  const apks = [
    'https://example.test/shelly-v1.0.0-arm64-v8a.apk',
    'https://example.test/shelly-v1.0.0-armeabi-v7a.apk',
    'https://example.test/shelly-v1.0.0-x86_64.apk',
  ];

  test('picks the APK for the best ABI the device supports', () {
    expect(pickApk(apks, ['armeabi-v7a', 'armeabi']), apks[1]);
    expect(pickApk(apks, ['x86_64', 'arm64-v8a']), apks[2]);
  });

  test('falls back to the first APK, and to none without APKs', () {
    expect(pickApk(apks, ['mips']), apks[0]);
    expect(
      pickApk(['https://example.test/shelly-v0.2.1.apk'], ['arm64-v8a']),
      'https://example.test/shelly-v0.2.1.apk',
    );
    expect(pickApk(const [], ['arm64-v8a']), isNull);
  });
}
