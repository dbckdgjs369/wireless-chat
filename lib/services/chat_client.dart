import 'dart:async';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/status.dart' as status;

import '../models/chat_message.dart';

class ChatClient {
  IOWebSocketChannel? _channel;
  final _events = StreamController<ChatMessage>.broadcast();
  final _connected = StreamController<bool>.broadcast();

  Stream<ChatMessage> get events => _events.stream;
  Stream<bool> get connected => _connected.stream;
  bool get isConnected => _channel != null;

  Future<void> connect({
    required String host,
    required int port,
    required String username,
  }) async {
    if (_channel != null) return;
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
