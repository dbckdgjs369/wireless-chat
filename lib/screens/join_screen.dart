import 'package:flutter/material.dart';

import '../services/chat_client.dart';
import '../services/chat_server.dart';
import 'chat_screen.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _nameController = TextEditingController();
  final _ipController = TextEditingController();
  String? _error;
  bool _connecting = false;

  Future<void> _connect() async {
    final name = _nameController.text.trim();
    final ip = _ipController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '닉네임을 입력하세요');
      return;
    }
    if (ip.isEmpty) {
      setState(() => _error = '호스트 IP를 입력하세요');
      return;
    }

    setState(() {
      _connecting = true;
      _error = null;
    });

    try {
      final client = ChatClient();
      await client.connect(
        host: ip,
        port: ChatServer.defaultPort,
        username: name,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen.guest(
            client: client,
            username: name,
            hostIP: ip,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _connecting = false;
        _error = '연결 실패: 호스트의 핫스팟과 IP를 확인하세요';
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('방 참여하기'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: const Text(
                '1. 호스트 친구의 핫스팟에 WiFi로 접속\n'
                '2. 호스트가 알려준 IP 주소를 아래에 입력\n'
                '3. 닉네임 적고 참여',
                style: TextStyle(fontSize: 14, height: 1.6),
              ),
            ),
            const SizedBox(height: 24),
            const Text('닉네임', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              maxLength: 20,
              decoration: const InputDecoration(
                hintText: '이름이나 별명',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            const Text('호스트 IP', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _ipController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: '예: 172.20.10.1',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.computer),
              ),
              style: const TextStyle(fontFamily: 'monospace'),
            ),
            const SizedBox(height: 24),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ),
            FilledButton(
              onPressed: _connecting ? null : _connect,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _connecting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('연결하기', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
