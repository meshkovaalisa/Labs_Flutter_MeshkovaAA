import 'package:flutter/material.dart';

import '../models/ar_model.dart';

class ArScreen extends StatelessWidget {
  const ArScreen({super.key, required this.model});

  final ArModel model;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Просмотр модели')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(model.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(model.description),
            const SizedBox(height: 20),
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      '3D-просмотр будет подключён в ЛР8',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
