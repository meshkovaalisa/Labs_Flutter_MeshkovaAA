import 'package:flutter/material.dart';

import '../models/ar_model.dart';
import '../repositories/model_repository.dart';
import '../repositories/repository_exception.dart';
import '../services/qr_parser.dart';
import '../widgets/scanner_frame.dart';

enum _ScannerPhase { waiting, processing, error }

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, required this.repository});

  final ModelRepository repository;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _dialogOpen = false;
  _ScannerPhase _phase = _ScannerPhase.waiting;

  void _setPhase(_ScannerPhase phase) {
    if (mounted && _dialogOpen) setState(() => _phase = phase);
  }

  Future<void> _openInput() async {
    if (_dialogOpen) return;
    setState(() => _dialogOpen = true);
    try {
      final model = await showDialog<ArModel>(
        context: context,
        builder: (_) => _IdentifierDialog(
          repository: widget.repository,
          onPhaseChanged: _setPhase,
        ),
      );
      if (!mounted || model == null) return;
      Navigator.of(context).pop<ArModel>(model);
    } finally {
      if (mounted) {
        setState(() {
          _dialogOpen = false;
          _phase = _ScannerPhase.waiting;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final active =
        !_dialogOpen &&
        _phase == _ScannerPhase.waiting &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    final status = switch (_phase) {
      _ScannerPhase.waiting => 'Ожидание идентификатора',
      _ScannerPhase.processing => 'Обработка идентификатора',
      _ScannerPhase.error => 'Проверьте введённый идентификатор',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Сканирование QR')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScannerFrame(active: active),
                const SizedBox(height: 16),
                Text(
                  status,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Камера будет подключена в ЛР7',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _dialogOpen ? null : _openInput,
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
    required this.repository,
    required this.onPhaseChanged,
  });

  final ModelRepository repository;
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

  Future<({ArModel? model, String? error})> _lookup(String input) async {
    final id = parseQrId(input);
    if (id == null) {
      return (model: null, error: 'Некорректный идентификатор');
    }
    try {
      final model = await widget.repository.getById(id);
      return (model: model, error: model == null ? 'Модель не найдена' : null);
    } on RepositoryException catch (error) {
      return (model: null, error: 'Ошибка поиска: ${error.message}');
    }
  }

  Future<void> _submit() async {
    if (_searching) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    widget.onPhaseChanged(_ScannerPhase.processing);
    final result = await _lookup(_controller.text);
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final model = result.model;
    if (model != null) {
      Navigator.of(context).pop<ArModel>(model);
      return;
    }
    setState(() {
      _searching = false;
      _error = result.error;
    });
    widget.onPhaseChanged(_ScannerPhase.error);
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
