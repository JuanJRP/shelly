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
}
