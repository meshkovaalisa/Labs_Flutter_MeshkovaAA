import 'package:flutter/material.dart';

import '../repositories/model_repository.dart';

class ScannerScreen extends StatelessWidget {
  const ScannerScreen({super.key, required this.repository});

  final ModelRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сканирование QR')),
      body: const SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code_scanner, size: 64),
                SizedBox(height: 16),
                Text(
                  'Камера будет подключена в ЛР7',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
