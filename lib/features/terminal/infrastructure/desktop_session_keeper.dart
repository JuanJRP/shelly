import '../domain/session_keeper.dart';

/// A desktop app is not stopped in the background, so sessions need no keeper; bells only show in the window.
class DesktopSessionKeeper implements SessionKeeper {
  const DesktopSessionKeeper();

  @override
  Future<void> update(List<String> titles) async {}

  @override
  Future<void> alert(String title, String body) async {}

  @override
  void onDisconnectAll(void Function() handler) {}
}
