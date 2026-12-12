/// Keeps the app process and its connections alive while sessions are open and the app is in the background.
abstract interface class SessionKeeper {
  Future<void> update(List<String> titles);
}
