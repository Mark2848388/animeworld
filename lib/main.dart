import 'package:flutter/material.dart';
import 'screens/main_shell.dart';

void main() => runApp(const AnimeWorldApp());

class AnimeWorldApp extends StatelessWidget {
  const AnimeWorldApp({super.key});

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF090A12);
    return MaterialApp(
      title: 'AnimeWorld',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF4F9A), brightness: Brightness.dark, surface: const Color(0xFF151522)),
        useMaterial3: true,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(backgroundColor: bg, surfaceTintColor: Colors.transparent),
      ),
      home: const MainShell(),
    );
  }
}
