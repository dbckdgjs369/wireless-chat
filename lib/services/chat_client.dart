import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/status.dart' as status;

import '../models/chat_message.dart';

class ChatClient {
  IOWebSocketChannel? _channel;
  String? _host;
  int? _port;
  String? _username;
  final _events = StreamController<ChatMessage>.broadcast();
  final _connected = StreamController<bool>.broadcast();

  Stream<ChatMessage> get events => _events.stream;
  Stream<bool> get connected => _connected.stream;
  bool get isConnected => _channel != null;
  String? get host => _host;
  int? get port => _port;

  Future<void> connect({
    required String host,
    required int port,
    required String username,
  }) async {
    if (_channel != null) return;
    _host = host;
    _port = port;
    _username = username;
    final uri = Uri.parse('ws://$host:$port');
    final channel = IOWebSocketChannel.connect(
      uri,
      connectTimeout: const Duration(seconds: 5),
    );
    _channel = channel;

    try {
      await channel.ready;
    } catch (e) {
      _channel = null;
      rethrow;
    }

    _connected.add(true);

    channel.sink.add(ChatMessage(
      kind: MessageKind.system,
      text: '__join:$username',
      timestamp: DateTime.now(),
    ).encode());

    channel.stream.listen(
      (data) {
        if (data is String) {
          final msg = ChatMessage.tryDecode(data);
          if (msg != null) _events.add(msg);
        }
      },
      onDone: _handleDisconnect,
      onError: (_) => _handleDisconnect(),
      cancelOnError: true,
    );
  }

  void send(String text) {
    final ch = _channel;
    if (ch == null) return;
    final msg = ChatMessage(
      kind: MessageKind.text,
      text: text,
      timestamp: DateTime.now(),
    );
    ch.sink.add(msg.encode());
  }

  /// 이미지 업로드 후 WS로 메타데이터 메시지 발송.
  /// thumbnailDataUri는 `data:image/jpeg;base64,...` 형식.
  Future<void> sendImage({
    required Uint8List originalBytes,
    required String mime,
    required String filename,
    required String thumbnailDataUri,
    int? width,
    int? height,
  }) async {
    final ch = _channel;
    final host = _host;
    final port = _port;
    if (ch == null || host == null || port == null) {
      throw StateError('연결되지 않음');
    }

    final uploadUri = Uri.parse('http://$host:$port/upload');
    final response = await http.post(
      uploadUri,
      headers: {
        'Content-Type': mime,
        'X-Filename': Uri.encodeComponent(filename),
      },
      body: originalBytes,
    );

    if (response.statusCode != 200) {
      throw StateError('업로드 실패 (${response.statusCode})');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final imageId = json['id'] as String;

    final msg = ChatMessage.image(
      from: _username ?? '익명',
      imageId: imageId,
      filename: filename,
      mime: mime,
      size: originalBytes.length,
      thumbnail: thumbnailDataUri,
      width: width,
      height: height,
    );
    ch.sink.add(msg.encode());
  }

  Future<void> disconnect() async {
    await _channel?.sink.close(status.goingAway);
    _channel = null;
    _connected.add(false);
  }

  void _handleDisconnect() {
    _channel = null;
    _connected.add(false);
  }
}
