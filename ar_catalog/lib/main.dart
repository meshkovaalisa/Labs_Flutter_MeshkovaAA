import 'package:flutter/material.dart';

import 'app.dart';
import 'data/sample_models.dart';
import 'repositories/memory_model_repository.dart';

void main() {
  final repository = MemoryModelRepository(sampleModels);
  runApp(ArCatalogApp(repository: repository));
}
