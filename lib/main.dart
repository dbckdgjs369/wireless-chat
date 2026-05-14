import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const NoInternetChatApp());
}

class NoInternetChatApp extends StatelessWidget {
  const NoInternetChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '인터넷 없이 채팅',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF667EEA),
          brightness: Brightness.light,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
