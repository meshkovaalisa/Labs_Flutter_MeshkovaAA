import '../models/ar_model.dart';

/// Последовательно ищет объект; отсутствие результата обозначается null.
ArModel? findModelById(Iterable<ArModel> models, int id) {
  for (final model in models) {
    if (model.id == id) return model;
  }
  return null;
}
