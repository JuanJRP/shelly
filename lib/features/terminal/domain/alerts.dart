typedef NotificationRequest = ({String? title, String body});

/// A notification asked for by a program: OSC 9 (`ESC ] 9 ; text BEL`, iTerm2) or OSC 777
/// (`ESC ] 777 ; notify ; title ; text BEL`, urxvt). OSC 9;4 is a progress report, not a notification.
NotificationRequest? notificationRequest(String code, List<String> args) {
  switch (code) {
    case '9' when args.isNotEmpty && args.first != '4':
      return (title: null, body: args.join(';'));
    case '777' when args.length >= 2 && args.first == 'notify':
      return (title: args[1], body: args.length > 2 ? args.sublist(2).join(';') : '');
    default:
      return null;
  }
}
