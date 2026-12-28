import 'package:flutter/material.dart';

import 'repositories/model_repository.dart';
import 'screens/home_screen.dart';
import 'services/scanner_camera.dart';

class ArCatalogApp extends StatelessWidget {
  const ArCatalogApp({super.key, required this.repository, this.cameraFactory});

  final ModelRepository repository;
  final ScannerCameraFactory? cameraFactory;

  @override
  Widget build(BuildContext context) {
    const wine = Color(0xFF531B24);
    const burgundy = Color(0xFF6A2931);
    const taupe = Color(0xFFC6B7A2);
    const parchment = Color(0xFFE7D8C3);
    const ivory = Color(0xFFF3ECE2);

    final colors = ColorScheme.fromSeed(
      seedColor: wine,
      brightness: Brightness.light,
      primary: wine,
      onPrimary: ivory,
      secondary: burgundy,
      onSecondary: ivory,
      surface: ivory,
      onSurface: wine,
      onSurfaceVariant: burgundy,
      surfaceContainer: parchment,
      surfaceContainerHighest: parchment,
      outline: burgundy,
      outlineVariant: taupe,
      primaryContainer: parchment,
      onPrimaryContainer: wine,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final text = base.textTheme.apply(bodyColor: wine, displayColor: wine);
    return MaterialApp(
      title: 'AR Catalog',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: ivory,
        textTheme: text.copyWith(
          titleLarge: text.titleLarge?.copyWith(
            fontFamily: 'serif',
            fontWeight: FontWeight.w600,
          ),
          headlineMedium: text.headlineMedium?.copyWith(
            fontFamily: 'serif',
            fontWeight: FontWeight.w600,
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: ivory,
          foregroundColor: wine,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            color: wine,
            fontFamily: 'serif',
            fontSize: 25,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        cardTheme: CardThemeData(
          color: parchment,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: taupe),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: wine,
            foregroundColor: ivory,
            minimumSize: const Size(0, 52),
            shape: const StadiumBorder(),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: ivory,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: parchment,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      home: HomeScreen(repository: repository, cameraFactory: cameraFactory),
    );
  }
}
