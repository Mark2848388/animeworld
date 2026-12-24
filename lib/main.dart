import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'screens/main_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const AnimeWorldApp());
}

class AnimeWorldApp extends StatelessWidget {
  const AnimeWorldApp({super.key});
  static const background = Color(0xFF080812);
  static const surface = Color(0xFF151522);
  static const accent = Color(0xFF9B5CFF);
  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark, surface: surface);
    return MaterialApp(
      title: 'AnimeWorld',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme.copyWith(primary: accent, secondary: const Color(0xFFFF4FA3), surface: surface),
        scaffoldBackgroundColor: background,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(backgroundColor: background, foregroundColor: Colors.white, surfaceTintColor: Colors.transparent, elevation: 0),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF10101A),
          indicatorColor: accent.withOpacity(.20),
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 10,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
          )),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          hintStyle: const TextStyle(color: Color(0xFF77758B), fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: Color(0x1FFFFFFF))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: accent, width: 1.3)),
        ),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
          backgroundColor: accent, foregroundColor: Colors.white, minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        )),
        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white, side: const BorderSide(color: Color(0x33FFFFFF)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), minimumSize: const Size(0, 48),
        )),
        dividerColor: const Color(0x18FFFFFF),
      ),
      home: const MainShell(),
    );
  }
}