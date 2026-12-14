import '../../../../core/i18n.dart';

/// A shell line that appends [publicKey] to `~/.ssh/authorized_keys` unless it is already there, with the
/// permissions sshd insists on. What `ssh-copy-id` does, typed into the session.
String authorizedKeysCommand(String publicKey, String comment) {
  String quote(String text) => "'${text.replaceAll("'", r"'\''")}'";
  final key = quote(publicKey.trim());
  final line = quote('${publicKey.trim()} $comment'.trim());
  return 'umask 077; mkdir -p ~/.ssh && touch ~/.ssh/authorized_keys && '
      '{ grep -qF $key ~/.ssh/authorized_keys || echo $line >> ~/.ssh/authorized_keys; } && '
      'echo "${tr('Clave añadida a ~/.ssh/authorized_keys')}"';
}
