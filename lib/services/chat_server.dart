import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../models/chat_message.dart';

class _Peer {
  final WebSocket socket;
  String username;
  _Peer(this.socket, this.username);
}

class _StoredImage {
  final Uint8List bytes;
  final String mime;
  final String filename;
  _StoredImage({required this.bytes, required this.mime, required this.filename});
}

class ChatServer {
  static const int defaultPort = 8888;
  static const int _maxImageBytes = 30 * 1024 * 1024; // 30MB

  HttpServer? _server;
  final List<_Peer> _peers = [];
  final Map<String, _StoredImage> _images = {};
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
    _images.clear();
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

  /// 호스트가 직접 이미지를 보낼 때 (HTTP 거치지 않고 메모리에 바로 저장)
  String storeImage(Uint8List bytes, String mime, String filename) {
    final id = _generateId();
    _images[id] = _StoredImage(bytes: bytes, mime: mime, filename: filename);
    return id;
  }

  void broadcastImageMessage(ChatMessage msg) {
    _events.add(msg);
    _broadcastRaw(msg.encode());
  }

  void _handleRequest(HttpRequest req) async {
    final path = req.uri.path;

    // 이미지 업로드: POST /upload
    if (req.method == 'POST' && path == '/upload') {
      await _handleUpload(req);
      return;
    }

    // 이미지 다운로드: GET /image/:id
    if (req.method == 'GET' && path.startsWith('/image/')) {
      final id = path.substring('/image/'.length);
      _handleImageDownload(req, id);
      return;
    }

    // WebSocket 업그레이드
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

  Future<void> _handleUpload(HttpRequest req) async {
    final contentLength = req.contentLength;
    if (contentLength > _maxImageBytes) {
      req.response.statusCode = HttpStatus.requestEntityTooLarge;
      await req.response.close();
      return;
    }

    try {
      final mime = req.headers.contentType?.mimeType ?? 'application/octet-stream';
      final filenameHeader = req.headers.value('x-filename') ?? 'image';
      final filename = Uri.decodeComponent(filenameHeader);

      final builder = BytesBuilder(copy: false);
      int total = 0;
      await for (final chunk in req) {
        total += chunk.length;
        if (total > _maxImageBytes) {
          req.response.statusCode = HttpStatus.requestEntityTooLarge;
          await req.response.close();
          return;
        }
        builder.add(chunk);
      }

      final bytes = builder.takeBytes();
      final id = _generateId();
      _images[id] = _StoredImage(bytes: bytes, mime: mime, filename: filename);

      req.response.statusCode = HttpStatus.ok;
      req.response.headers.contentType = ContentType.json;
      req.response.write('{"id":"$id","size":${bytes.length}}');
      await req.response.close();
    } catch (_) {
      try {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      } catch (_) {}
    }
  }

  void _handleImageDownload(HttpRequest req, String id) async {
    final img = _images[id];
    if (img == null) {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
      return;
    }
    req.response.statusCode = HttpStatus.ok;
    req.response.headers.contentType = ContentType.parse(img.mime);
    req.response.headers.contentLength = img.bytes.length;
    req.response.headers.set(
      'Content-Disposition',
      "attachment; filename*=UTF-8''${Uri.encodeComponent(img.filename)}",
    );
    req.response.add(img.bytes);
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
      return;
    }

    if (msg.kind == MessageKind.image && msg.imageId != null) {
      // 게스트가 업로드 완료 후 보낸 이미지 메시지 → 발신자 이름만 정정해서 브로드캐스트
      final relay = ChatMessage.image(
        from: peer.username,
        imageId: msg.imageId!,
        filename: msg.filename ?? 'image',
        mime: msg.mime ?? 'image/jpeg',
        size: msg.size ?? 0,
        thumbnail: msg.thumbnail ?? '',
        width: msg.width,
        height: msg.height,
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

  String _generateId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    final rand = (now ^ identityHashCode(this)).toRadixString(36);
    return '${now.toRadixString(36)}-$rand';
  }
}

class _HostLocalSocket implements WebSocket {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
