import 'package:flutter/material.dart';

import 'game_screen.dart';

void main() => runApp(const MahjonggApp());

class MahjonggApp extends StatelessWidget {
  const MahjonggApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mahjongg',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF17703C), brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF07211A),
        tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 400)),
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}
