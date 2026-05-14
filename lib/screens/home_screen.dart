import 'package:flutter/material.dart';

import 'host_screen.dart';
import 'join_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              children: [
                const SizedBox(height: 60),
                const Icon(Icons.wifi_tethering, size: 80, color: Colors.white),
                const SizedBox(height: 20),
                const Text(
                  '인터넷 없이 채팅',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '핫스팟만 공유하면 4명까지 채팅',
                  style: TextStyle(fontSize: 15, color: Colors.white70),
                ),
                const Spacer(),
                _ModeCard(
                  icon: Icons.wifi_tethering,
                  title: '방 만들기',
                  subtitle: '핫스팟을 켜고 다른 친구들을 초대',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HostScreen()),
                  ),
                ),
                const SizedBox(height: 16),
                _ModeCard(
                  icon: Icons.login,
                  title: '방 참여하기',
                  subtitle: '친구의 핫스팟에 접속해서 입장',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const JoinScreen()),
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  '✈️ 비행기 모드에서도 동작\n📡 핫스팟만 켜면 같은 망 형성',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF667EEA).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFF667EEA), size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black38),
            ],
          ),
        ),
      ),
    );
  }
}
