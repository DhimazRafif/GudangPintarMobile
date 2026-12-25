import 'package:flutter/material.dart';

import 'login_page.dart';

void main() {
  runApp(const GudangPintarApp());
}

class GudangPintarApp extends StatelessWidget {
  const GudangPintarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gudang Pintar',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E8354),
          primary: const Color(0xFF0E8354),
        ),
      ),
      home: const LoginPage(),
    );
  }
}
