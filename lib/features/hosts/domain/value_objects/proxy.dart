enum ProxyKind { socks5, http }

typedef ProxyEndpoint = ({ProxyKind kind, String host, int port, String? username, String? password});

/// `socks5://[user:pass@]host:port` or `http://[user:pass@]host:port`; null for anything else.
ProxyEndpoint? parseProxy(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) return null;
  final kind = switch (uri.scheme) {
    'socks5' || 'socks' => ProxyKind.socks5,
    'http' => ProxyKind.http,
    _ => null,
  };
  if (kind == null) return null;
  final credentials = uri.userInfo.isEmpty ? null : uri.userInfo.split(':');
  return (
    kind: kind,
    host: uri.host,
    port: uri.hasPort ? uri.port : (kind == ProxyKind.socks5 ? 1080 : 8080),
    username: credentials == null ? null : Uri.decodeComponent(credentials.first),
    password: credentials == null || credentials.length < 2
        ? null
        : Uri.decodeComponent(credentials.sublist(1).join(':')),
  );
}
