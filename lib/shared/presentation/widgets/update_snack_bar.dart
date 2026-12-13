import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Android downloads the APK and then asks to confirm the install; other platforms get the release page.
SnackBar updateSnackBar(String version, Uri download) => SnackBar(
  content: Text('Shelly $version disponible'),
  duration: const Duration(seconds: 10),
  action: SnackBarAction(
    label: 'Descargar',
    onPressed: () => launchUrl(download, mode: LaunchMode.externalApplication),
  ),
);
