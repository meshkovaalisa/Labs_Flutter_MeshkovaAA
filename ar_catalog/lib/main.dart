import 'package:flutter/material.dart';

import 'app.dart';
import 'data/database_service.dart';
import 'repositories/sqlite_model_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = SqliteModelRepository(DatabaseService());
  runApp(ArCatalogApp(repository: repository));
}
