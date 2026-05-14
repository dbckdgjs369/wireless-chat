import 'dart:convert';

enum MessageKind { text, system, userList }

class ChatMessage {
  final MessageKind kind;
  final String? from;
  final String text;
  final DateTime timestamp;
  final List<String>? userList;

  const ChatMessage({
    required this.kind,
    this.from,
    required this.text,
    required this.timestamp,
    this.userList,
  });

  factory ChatMessage.text({required String from, required String text}) =>
      ChatMessage(
        kind: MessageKind.text,
        from: from,
        text: text,
        timestamp: DateTime.now(),
      );

  factory ChatMessage.system(String text) => ChatMessage(
        kind: MessageKind.system,
        text: text,
        timestamp: DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        if (from != null) 'from': from,
        'text': text,
        'timestamp': timestamp.millisecondsSinceEpoch,
        if (userList != null) 'userList': userList,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        kind: MessageKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => MessageKind.text,
        ),
        from: json['from'] as String?,
        text: (json['text'] ?? '') as String,
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (json['timestamp'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ),
        userList: (json['userList'] as List?)?.cast<String>(),
      );

  String encode() => jsonEncode(toJson());

  static ChatMessage? tryDecode(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return ChatMessage.fromJson(map);
    } catch (_) {
      return null;
    }
  }
}
