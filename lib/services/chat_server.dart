import 'dart:async';
import 'dart:io';

import '../models/chat_message.dart';

class _Peer {
  final WebSocket socket;
  String username;
  _Peer(this.socket, this.username);
}

class ChatServer {
  static const int defaultPort = 8888;

  HttpServer? _server;
  final List<_Peer> _peers = [];
  final _events = StreamController<ChatMessage>.broadcast();

  Stream<ChatMessage> get events => _events.stream;
  bool get isRunning => _server != null;
  int get port => _server?.port ?? defaultPort;
  int get peerCount => _peers.length;

  Future<void> start({int port = defaultPort, required String hostUsername}) async {
    if (_server != null) return;
    _server = await HttpServer.bind(InternetAddress.anyIPv4, port, shared: false);
    _server!.listen(_handleRequest);
    _peers.add(_Peer(_HostLocalSocket(), hostUsername));
    _broadcastSystem('$hostUsername 님(호스트)이 방을 열었습니다');
    _broadcastUserList();
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    for (final p in _peers) {
      if (p.socket is _HostLocalSocket) continue;
      await p.socket.close();
    }
    _peers.clear();
  }

  void sendFromHost(String username, String text) {
    final msg = ChatMessage.text(from: username, text: text);
    _events.add(msg);
    _broadcastRaw(msg.encode());
  }

  void _handleRequest(HttpRequest req) async {
    if (WebSocketTransformer.isUpgradeRequest(req)) {
      try {
        final ws = await WebSocketTransformer.upgrade(req);
        _handleClient(ws);
      } catch (_) {}
      return;
    }
    req.response.statusCode = HttpStatus.notFound;
    await req.response.close();
  }

  void _handleClient(WebSocket ws) {
    final peer = _Peer(ws, '익명');
    _peers.add(peer);
    ws.listen(
      (data) => _onMessage(peer, data),
      onDone: () => _onDisconnect(peer),
      onError: (_) => _onDisconnect(peer),
      cancelOnError: true,
    );
  }

  void _onMessage(_Peer peer, dynamic data) {
    if (data is! String) return;
    final msg = ChatMessage.tryDecode(data);
    if (msg == null) return;

    if (msg.kind == MessageKind.system && msg.text.startsWith('__join:')) {
      peer.username = msg.text.substring('__join:'.length).trim();
      if (peer.username.isEmpty) peer.username = '익명';
      _broadcastSystem('${peer.username} 님이 입장했습니다');
      _broadcastUserList();
      return;
    }

    if (msg.kind == MessageKind.text) {
      final relay = ChatMessage(
        kind: MessageKind.text,
        from: peer.username,
        text: msg.text,
        timestamp: DateTime.now(),
      );
      _events.add(relay);
      _broadcastRaw(relay.encode());
    }
  }

  void _onDisconnect(_Peer peer) {
    _peers.remove(peer);
    _broadcastSystem('${peer.username} 님이 나갔습니다');
    _broadcastUserList();
  }

  void _broadcastSystem(String text) {
    final msg = ChatMessage.system(text);
    _events.add(msg);
    _broadcastRaw(msg.encode());
  }

  void _broadcastUserList() {
    final names = _peers.map((p) => p.username).toList();
    final msg = ChatMessage(
      kind: MessageKind.userList,
      text: '',
      timestamp: DateTime.now(),
      userList: names,
    );
    _events.add(msg);
    _broadcastRaw(msg.encode());
  }

  void _broadcastRaw(String data) {
    for (final p in _peers) {
      if (p.socket is _HostLocalSocket) continue;
      try {
        p.socket.add(data);
      } catch (_) {}
    }
  }
}

class _HostLocalSocket implements WebSocket {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
