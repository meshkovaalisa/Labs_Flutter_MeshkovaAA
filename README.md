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
