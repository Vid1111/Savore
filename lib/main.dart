import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'widgets.dart';

void main() => runApp(const SavoreApp());

class SavoreApp extends StatelessWidget {
  const SavoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF17211B);
    final scheme = ColorScheme.fromSeed(seedColor: brandGreen).copyWith(
      primary: deepGreen,
      secondaryContainer: mint,
      surface: background,
      onSurface: ink,
    );
    const card = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22)));
    const field = UnderlineInputBorder(
        borderSide: BorderSide.none, borderRadius: BorderRadius.all(Radius.circular(20)));
    const pill = StadiumBorder();
    return MaterialApp(
      title: 'Savoré',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
            backgroundColor: background, surfaceTintColor: Colors.transparent, centerTitle: false),
        cardTheme: const CardThemeData(
            color: Colors.white, elevation: 0, margin: EdgeInsets.symmetric(vertical: 5), shape: card),
        chipTheme: const ChipThemeData(backgroundColor: Colors.white, side: BorderSide.none, shape: pill),
        // White on brandGreen is about 3:1, so button text is large and bold.
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
                backgroundColor: brandGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                minimumSize: const Size(64, 52),
                shape: pill)),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52), shape: pill)),
        searchBarTheme: const SearchBarThemeData(
            backgroundColor: WidgetStatePropertyAll(Colors.white), elevation: WidgetStatePropertyAll(0)),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: field,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
