import 'dart:async';

import 'package:flutter/material.dart';

import '../models/ar_model.dart';
import '../repositories/model_repository.dart';
import '../services/qr_catalog_service.dart';
import '../services/scanner_camera.dart';
import '../widgets/scanner_frame.dart';

enum _ScannerPhase {
  waiting,
  processing,
  invalid,
  notFound,
  storageError,
  cameraError,
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    super.key,
    required this.repository,
    this.cameraFactory,
  });

  final ModelRepository repository;
  final ScannerCameraFactory? cameraFactory;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  late final ScannerCamera _camera;
  late final QrCatalogService _service;
  Future<void> _cameraQueue = Future.value();
  bool _dialogOpen = false;
  bool _locked = false;
  bool _closed = false;
  bool _routeCurrent = false;
  bool _resumed = true;
  bool _cameraRequestInFlight = false;
  int _operation = 0;
  String? _message;
  _ScannerPhase _phase = _ScannerPhase.waiting;

  @override
  void initState() {
    super.initState();
    _camera = (widget.cameraFactory ?? MobileScannerCamera.new)();
    _service = QrCatalogService(widget.repository);
    final binding = WidgetsBinding.instance;
    _resumed =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (_routeCurrent != current) {
      _routeCurrent = current;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_closed) unawaited(_syncCamera());
      });
    }
  }

  bool get _shouldRun =>
      !_closed &&
      _resumed &&
      _routeCurrent &&
      !_dialogOpen &&
      !_locked &&
      !_cameraRequestInFlight &&
      _phase == _ScannerPhase.waiting;

  // Start, stop и dispose всегда идут последовательно, даже при смене lifecycle.
  Future<void> _syncCamera() {
    _cameraQueue = _cameraQueue.then((_) async {
      if (_closed) return;
      try {
        if (_shouldRun && !_camera.running) {
          await _camera.start();
        } else if (!_shouldRun && _camera.running) {
          await _camera.stop();
        }
      } catch (error) {
        if (mounted && !_closed) {
          setState(() {
            _operation++;
            _locked = true;
            _phase = _ScannerPhase.cameraError;
            _message = cameraErrorMessage(error);
          });
        }
        return;
      }
      if (mounted && !_closed) setState(() {});
    });
    return _cameraQueue;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_closed) return;
    setState(() {
      _resumed = state == AppLifecycleState.resumed;
      if (!_resumed && !_dialogOpen && _phase == _ScannerPhase.processing) {
        _operation++;
        _locked = false;
        _phase = _ScannerPhase.waiting;
      }
    });
    // При системном запросе разрешения старт ещё может быть незавершён.
    // Очередь дождётся его и не запустит второй start. Отказ сохраняет cameraError.
    if (!_resumed || _camera.hasPermission || _phase == _ScannerPhase.waiting) {
      unawaited(_syncCamera());
    }
  }

  bool _isCurrent(int operation) =>
      mounted &&
      !_closed &&
      _resumed &&
      operation == _operation &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  void _onDetect(List<String?> values) {
    if (!_shouldRun || !_camera.running) return;
    String? raw;
    for (final value in values) {
      if (value != null) {
        raw = value;
        break;
      }
    }
    if (raw == null) return;
    // Блокировка синхронна: следующие кадры не доходят даже до stop.
    final operation = ++_operation;
    setState(() {
      _locked = true;
      _cameraRequestInFlight = true;
      _phase = _ScannerPhase.processing;
      _message = null;
    });
    unawaited(_resolve(raw, operation));
  }

  Future<void> _resolve(String raw, int operation) async {
    try {
      await _syncCamera();
      if (!_isCurrent(operation) || _phase != _ScannerPhase.processing) return;
      final result = await _service.resolve(raw);
      if (!mounted || !_isCurrent(operation)) return;
      if (result.kind == QrResultKind.found) {
        Navigator.of(context).pop<ArModel>(result.model);
        return;
      }
      setState(() {
        _phase = switch (result.kind) {
          QrResultKind.invalid => _ScannerPhase.invalid,
          QrResultKind.notFound => _ScannerPhase.notFound,
          QrResultKind.storageError => _ScannerPhase.storageError,
          QrResultKind.found => _ScannerPhase.processing,
        };
        _message = result.message;
      });
    } finally {
      if (mounted && !_closed) {
        setState(() => _cameraRequestInFlight = false);
        // Отменённый при уходе в фон запрос завершился. Только теперь
        // можно возобновить камеру, если экран снова активен.
        if (operation != _operation && _shouldRun) unawaited(_syncCamera());
      }
    }
  }

  void _retry() {
    if (_closed ||
        _dialogOpen ||
        !_resumed ||
        _phase == _ScannerPhase.waiting) {
      return;
    }
    setState(() {
      _operation++;
      _locked = false;
      _message = null;
      _phase = _ScannerPhase.waiting;
    });
    unawaited(_syncCamera());
  }

  void _setPhase(_ScannerPhase phase) {
    if (mounted && _dialogOpen && !_closed) setState(() => _phase = phase);
  }

  Future<void> _openInput() async {
    if (_dialogOpen ||
        _closed ||
        _cameraRequestInFlight ||
        _phase == _ScannerPhase.processing) {
      return;
    }
    final previousPhase = _phase;
    final previousMessage = _message;
    final previousLocked = _locked;
    final operation = ++_operation;
    setState(() => _dialogOpen = true);
    await _syncCamera();
    if (!mounted || !_isCurrent(operation)) {
      if (mounted && !_closed) {
        setState(() => _dialogOpen = false);
        unawaited(_syncCamera());
      }
      return;
    }
    final model = await showDialog<ArModel>(
      context: context,
      builder: (_) =>
          _IdentifierDialog(service: _service, onPhaseChanged: _setPhase),
    );
    if (!mounted || _closed) return;
    if (model != null &&
        _resumed &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      Navigator.of(context).pop<ArModel>(model);
      return;
    }
    setState(() {
      _dialogOpen = false;
      _phase = previousPhase;
      _message = previousMessage;
      _locked = previousLocked;
    });
    unawaited(_syncCamera());
  }

  @override
  void dispose() {
    _closed = true;
    _operation++;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(
      _cameraQueue.then((_) async {
        try {
          await _camera.stop();
        } catch (error) {
          debugPrint('Не удалось остановить камеру: $error');
        }
        try {
          await _camera.dispose();
        } catch (error) {
          debugPrint('Не удалось освободить камеру: $error');
        }
      }),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = _shouldRun && _camera.running;
    final status = switch (_phase) {
      _ScannerPhase.waiting =>
        active ? 'Ожидание QR-кода' : 'Подготовка камеры',
      _ScannerPhase.processing => 'Обработка идентификатора',
      _ScannerPhase.invalid => 'Некорректный QR-код',
      _ScannerPhase.notFound => 'Модель не найдена',
      _ScannerPhase.storageError => 'Ошибка чтения каталога',
      _ScannerPhase.cameraError => 'Камера недоступна',
    };
    final canRetry =
        !_dialogOpen &&
        _phase != _ScannerPhase.waiting &&
        _phase != _ScannerPhase.processing;
    return Scaffold(
      appBar: AppBar(title: const Text('Сканирование QR')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _camera.preview(_onDetect),
                          Center(
                            child: IgnorePointer(
                              child: ScannerFrame(
                                active: active,
                                overlay: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  status,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                if (_message != null) ...[
                  const SizedBox(height: 8),
                  Text(_message!, textAlign: TextAlign.center),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Наведите камеру на QR с числом',
                  textAlign: TextAlign.center,
                ),
                if (canRetry) ...[
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _retry,
                    child: Text(
                      _phase == _ScannerPhase.cameraError
                          ? 'Повторить'
                          : 'Сканировать снова',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _dialogOpen || _phase == _ScannerPhase.processing
                      ? null
                      : _openInput,
                  child: const Text(
                    'Проверка идентификатора без камеры',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IdentifierDialog extends StatefulWidget {
  const _IdentifierDialog({
    required this.service,
    required this.onPhaseChanged,
  });

  final QrCatalogService service;
  final ValueChanged<_ScannerPhase> onPhaseChanged;

  @override
  State<_IdentifierDialog> createState() => _IdentifierDialogState();
}

class _IdentifierDialogState extends State<_IdentifierDialog> {
  final _controller = TextEditingController();
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_searching) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    widget.onPhaseChanged(_ScannerPhase.processing);
    final result = await widget.service.resolve(_controller.text);
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final model = result.model;
    if (model != null) {
      Navigator.of(context).pop<ArModel>(model);
      return;
    }
    setState(() {
      _searching = false;
      _error = result.message;
    });
    widget.onPhaseChanged(_ScannerPhase.waiting);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Проверка идентификатора без камеры'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            enabled: !_searching,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Идентификатор модели',
              errorText: _error,
            ),
          ),
          if (_searching) ...[
            const SizedBox(height: 16),
            const Text('Поиск модели…'),
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _searching ? null : _submit,
          child: const Text('Найти'),
        ),
      ],
    );
  }
}
