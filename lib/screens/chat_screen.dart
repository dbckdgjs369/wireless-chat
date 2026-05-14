import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/chat_message.dart';
import '../services/chat_client.dart';
import '../services/chat_server.dart';

class ChatScreen extends StatefulWidget {
  final ChatServer? server;
  final ChatClient? client;
  final String username;
  final String hostIP;

  const ChatScreen._({
    this.server,
    this.client,
    required this.username,
    required this.hostIP,
  });

  factory ChatScreen.host({
    required ChatServer server,
    required String username,
    required String hostIP,
  }) =>
      ChatScreen._(server: server, username: username, hostIP: hostIP);

  factory ChatScreen.guest({
    required ChatClient client,
    required String username,
    required String hostIP,
  }) =>
      ChatScreen._(client: client, username: username, hostIP: hostIP);

  bool get isHost => server != null;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  List<String> _users = [];
  StreamSubscription? _sub;
  StreamSubscription? _connSub;

  @override
  void initState() {
    super.initState();
    _bindStreams();
  }

  void _bindStreams() {
    if (widget.isHost) {
      _sub = widget.server!.events.listen(_onMessage);
    } else {
      _sub = widget.client!.events.listen(_onMessage);
      _connSub = widget.client!.connected.listen((connected) {
        if (!connected && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('연결이 끊어졌습니다')),
          );
        }
      });
    }
  }

  void _onMessage(ChatMessage msg) {
    if (!mounted) return;
    if (msg.kind == MessageKind.userList) {
      setState(() => _users = msg.userList ?? []);
      return;
    }
    setState(() => _messages.add(msg));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    if (widget.isHost) {
      widget.server!.sendFromHost(widget.username, text);
    } else {
      widget.client!.send(text);
    }
    _textController.clear();
  }

  void _showUsers() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '참여자 (${_users.length}명)',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ..._users.map(
                (u) => ListTile(
                  leading: const Icon(Icons.person, color: Colors.green),
                  title: Text(u + (u == widget.username ? ' (나)' : '')),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHostInfo() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('호스트 정보'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('친구들에게 이 IP 주소를 알려주세요'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      widget.hostIP,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.hostIP));
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('IP 복사됨'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmLeave() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(widget.isHost ? '방을 닫으시겠어요?' : '나가시겠어요?'),
        content: Text(
          widget.isHost
              ? '방을 닫으면 모든 참여자의 연결이 끊깁니다.'
              : '채팅방에서 나갑니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(widget.isHost ? '닫기' : '나가기'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _connSub?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    widget.server?.stop();
    widget.client?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final shouldLeave = await _confirmLeave();
        if (!shouldLeave) return;
        if (!mounted) return;
        navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(widget.isHost ? '내 방' : '연결됨'),
            ],
          ),
          actions: [
            if (widget.isHost)
              IconButton(
                icon: const Icon(Icons.qr_code_2),
                tooltip: '호스트 정보',
                onPressed: _showHostInfo,
              ),
            TextButton.icon(
              onPressed: _showUsers,
              icon: const Icon(Icons.people, size: 18),
              label: Text('${_users.length}'),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: Container(
                color: const Color(0xFFF5F5F7),
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  itemCount: _messages.length,
                  itemBuilder: (context, i) =>
                      _MessageItem(message: _messages[i], me: widget.username),
                ),
              ),
            ),
            _Composer(controller: _textController, onSend: _send),
          ],
        ),
      ),
    );
  }
}

class _MessageItem extends StatelessWidget {
  final ChatMessage message;
  final String me;

  const _MessageItem({required this.message, required this.me});

  @override
  Widget build(BuildContext context) {
    if (message.kind == MessageKind.system) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            message.text,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ),
      );
    }

    final mine = message.from == me;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment:
            mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment:
                  mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!mine && message.from != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 2),
                    child: Text(
                      message.from!,
                      style:
                          const TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ),
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: mine ? const Color(0xFF007AFF) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: mine ? Colors.white : Colors.black,
                      fontSize: 15,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Text(
                    _formatTime(message.timestamp),
                    style: const TextStyle(fontSize: 10, color: Colors.black38),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime t) {
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${pad(t.hour)}:${pad(t.minute)}';
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const _Composer({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  decoration: InputDecoration(
                    hintText: '메시지 입력',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onSend,
                style: FilledButton.styleFrom(
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(12),
                ),
                child: const Icon(Icons.send, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
