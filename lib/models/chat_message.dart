import 'dart:convert';

enum MessageKind { text, system, userList, image }

class ChatMessage {
  final MessageKind kind;
  final String? from;
  final String text;
  final DateTime timestamp;
  final List<String>? userList;

  // 이미지 메시지 전용 필드
  final String? imageId;
  final String? filename;
  final String? mime;
  final int? size;
  final String? thumbnail; // base64 data URI
  final int? width;
  final int? height;

  const ChatMessage({
    required this.kind,
    this.from,
    required this.text,
    required this.timestamp,
    this.userList,
    this.imageId,
    this.filename,
    this.mime,
    this.size,
    this.thumbnail,
    this.width,
    this.height,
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

  factory ChatMessage.image({
    required String from,
    required String imageId,
    required String filename,
    required String mime,
    required int size,
    required String thumbnail,
    int? width,
    int? height,
  }) =>
      ChatMessage(
        kind: MessageKind.image,
        from: from,
        text: filename,
        timestamp: DateTime.now(),
        imageId: imageId,
        filename: filename,
        mime: mime,
        size: size,
        thumbnail: thumbnail,
        width: width,
        height: height,
      );

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        if (from != null) 'from': from,
        'text': text,
        'timestamp': timestamp.millisecondsSinceEpoch,
        if (userList != null) 'userList': userList,
        if (imageId != null) 'imageId': imageId,
        if (filename != null) 'filename': filename,
        if (mime != null) 'mime': mime,
        if (size != null) 'size': size,
        if (thumbnail != null) 'thumbnail': thumbnail,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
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
        imageId: json['imageId'] as String?,
        filename: json['filename'] as String?,
        mime: json['mime'] as String?,
        size: json['size'] as int?,
        thumbnail: json['thumbnail'] as String?,
        width: json['width'] as int?,
        height: json['height'] as int?,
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
