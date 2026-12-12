import 'package:flutter/services.dart';

import '../domain/services/text_file_picker.dart';

class DocumentTextFilePicker implements TextFilePicker {
  const DocumentTextFilePicker();

  static const _channel = MethodChannel('shelly/folder');

  @override
  Future<String?> pickText() => _channel.invokeMethod<String>('openText');
}
