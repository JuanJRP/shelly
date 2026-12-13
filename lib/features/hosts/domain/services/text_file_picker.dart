abstract interface class TextFilePicker {
  /// The picked file's text, or null when the user backs out.
  Future<String?> pickText();
}
