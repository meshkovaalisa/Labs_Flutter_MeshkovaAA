# AR Catalog — лабораторные работы по Dart и Flutter

## ЛР №1. Модель предметной области на Dart

Консольная основа каталога хранит три модели, проверяет строку QR и ищет объект по идентификатору. Камера, Flutter-интерфейс и GLB появятся в следующих лабораторных.

Окружение: Dart 3.13.5 (Flutter 3.47.6 на рабочем компьютере), Git.

Из корня репозитория в PowerShell:

```powershell
cd dart_foundations
dart pub get
dart run
```

Введите 1, 2 или 3 для поиска; q — выход. Краевые пробелы и ведущие нули допустимы. Ошибка формата и отсутствие объекта различаются.

Проверки из dart_foundations:

```powershell
dart format --output=none --set-exit-if-changed bin lib test
dart analyze
dart test
```

Пути assets/models/ и assets/previews/ пока являются метаданными.

## ЛР №2. Слой модели и репозитория

Консоль использует асинхронный интерфейс `ModelRepository`. Реализация
`MemoryModelRepository` хранит записи в Map по постоянным идентификаторам,
возвращает отсортированный неизменяемый снимок и поддерживает CRUD.
Изменения существуют только до завершения процесса.

Из `dart_foundations`:

```powershell
dart run
dart run bin/dart_foundations.dart --crud-demo
dart analyze
dart test
```

Первый режим выполняет поиск по QR-идентификатору. Второй демонстрирует
добавление, чтение, обновление и удаление временной записи с id 1001.
Отсутствие записи возвращает null или false; дубликат при вставке вызывает
`RepositoryException`, а некорректный диапазон идентификатора — `ArgumentError`.
