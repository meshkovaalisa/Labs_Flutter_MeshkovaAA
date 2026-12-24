import '../models/ar_model.dart';

/// Возвращает допустимый ID или null, если текст QR некорректен.
int? parseQrId(String? text) {
  if (text == null) return null;
  final normalized = text.trim();
  if (!RegExp(r'^[0-9]+$').hasMatch(normalized)) return null;

  final id = int.tryParse(normalized);
  if (id == null || id < ArModel.minId || id > ArModel.maxId) return null;
  return id;
}
