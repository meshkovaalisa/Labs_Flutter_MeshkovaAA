import 'package:flutter/material.dart';

import '../models/ar_model.dart';
import '../repositories/model_repository.dart';
import '../repositories/repository_exception.dart';

/// Изменение или удаление одной записи без отдельного экрана.
class CatalogModelDialog extends StatefulWidget {
  const CatalogModelDialog({
    super.key,
    required this.model,
    required this.repository,
    required this.delete,
  });

  final ArModel model;
  final ModelRepository repository;
  final bool delete;

  @override
  State<CatalogModelDialog> createState() => _CatalogModelDialogState();
}

class _CatalogModelDialogState extends State<CatalogModelDialog> {
  late final TextEditingController _title;
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.model.title);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || (!widget.delete && !_form.currentState!.validate())) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final model = widget.model;
      final changed = widget.delete
          ? await widget.repository.delete(model.id)
          : await widget.repository.update(
              ArModel(
                id: model.id,
                title: _title.text,
                description: model.description,
                modelPath: model.modelPath,
                previewPath: model.previewPath,
                scale: model.scale,
              ),
            );
      if (!mounted) return;
      if (!changed) {
        setState(() {
          _saving = false;
          _error = 'Модель уже отсутствует в каталоге';
        });
        return;
      }
      Navigator.of(context).pop(true);
    } on RepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.delete ? 'Удалить модель?' : 'Изменить название'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.delete)
              Text('«${widget.model.title}» будет удалена из каталога.')
            else
              Form(
                key: _form,
                child: TextFormField(
                  controller: _title,
                  enabled: !_saving,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Название'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Введите название'
                      : null,
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_saving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(widget.delete ? 'Удалить' : 'Сохранить'),
        ),
      ],
    ),
  );
}
