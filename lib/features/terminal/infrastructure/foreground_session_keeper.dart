import 'package:flutter/services.dart';

import '../domain/session_keeper.dart';

class ForegroundSessionKeeper implements SessionKeeper {
  const ForegroundSessionKeeper();

  static const _channel = MethodChannel('shelly/sessions');

  @override
  Future<void> update(List<String> titles) async {
    try {
      await _channel.invokeMethod<void>('update', titles);
    } on PlatformException {
      // Without the service sessions still work; Android may just close them sooner in the background.
    }
  }

  @override
  Future<void> alert(String title, String body) async {
    try {
      await _channel.invokeMethod<void>('alert', {'title': title, 'body': body});
    } on PlatformException {
      // Notifications denied or unavailable: the alert is simply not shown.
    }
  }

  @override
  void onDisconnectAll(void Function() handler) => _channel.setMethodCallHandler((call) async {
    if (call.method == 'disconnectAll') handler();
  });
}
