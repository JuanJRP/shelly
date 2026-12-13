import 'package:file_selector/file_selector.dart';

import '../domain/services/text_file_picker.dart';

class FileSelectorTextFilePicker implements TextFilePicker {
  const FileSelectorTextFilePicker();

  @override
  Future<String?> pickText() async => (await openFile())?.readAsString();
}
