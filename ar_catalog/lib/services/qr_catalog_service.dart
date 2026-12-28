import '../models/ar_model.dart';
import '../repositories/model_repository.dart';
import '../repositories/repository_exception.dart';
import 'qr_parser.dart';

enum QrResultKind { invalid, notFound, found, storageError }

class QrResult {
  const QrResult(this.kind, {this.model, this.message});
  final QrResultKind kind;
  final ArModel? model;
  final String? message;
}

/// Один сценарий поиска для камеры и ручного ввода.
class QrCatalogService {
  const QrCatalogService(this.repository);
  final ModelRepository repository;

  Future<QrResult> resolve(String? rawValue) async {
    final id = parseQrId(rawValue);
    if (id == null) {
      return const QrResult(
        QrResultKind.invalid,
        message: 'Некорректный идентификатор',
      );
    }
    try {
      final model = await repository.getById(id);
      return model == null
          ? const QrResult(QrResultKind.notFound, message: 'Модель не найдена')
          : QrResult(QrResultKind.found, model: model);
    } on RepositoryException catch (error) {
      return QrResult(
        QrResultKind.storageError,
        message: 'Ошибка поиска: ${error.message}',
      );
    }
  }
}
