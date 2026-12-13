/// Keeps the app process and its connections alive while sessions are open and the app is in the background.
abstract interface class SessionKeeper {
  Future<void> update(List<String> titles);

  /// Tells the user about a session they are not looking at.
  Future<void> alert(String title, String body);

  /// [handler] runs when the user ends every session from outside the app, like the notification's button.
  void onDisconnectAll(void Function() handler);
}
