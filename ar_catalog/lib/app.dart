import 'package:flutter/material.dart';

import 'repositories/model_repository.dart';
import 'screens/home_screen.dart';

class ArCatalogApp extends StatelessWidget {
  const ArCatalogApp({super.key, required this.repository});

  final ModelRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AR Catalog',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF285A77)),
      ),
      home: HomeScreen(repository: repository),
    );
  }
}
