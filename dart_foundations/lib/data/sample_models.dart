import '../models/ar_model.dart';

/// Три исходных объекта каталога с постоянными идентификаторами.
final List<ArModel> sampleModels = List.unmodifiable([
  ArModel(
    id: 1,
    title: 'Робот',
    description: 'Учебная модель робота с механическими деталями.',
    modelPath: 'assets/models/robot.glb',
    previewPath: 'assets/previews/robot.png',
    scale: 1.0,
  ),
  ArModel(
    id: 2,
    title: 'Космический шлем',
    description: 'Защитный шлем для работы в открытом космосе.',
    modelPath: 'assets/models/helmet.glb',
    previewPath: 'assets/previews/helmet.png',
    scale: 1.0,
  ),
  ArModel(
    id: 3,
    title: 'Спутник',
    description: 'Модель искусственного спутника с солнечными панелями.',
    modelPath: 'assets/models/satellite.glb',
    previewPath: 'assets/previews/satellite.png',
    scale: 1.0,
  ),
]);
