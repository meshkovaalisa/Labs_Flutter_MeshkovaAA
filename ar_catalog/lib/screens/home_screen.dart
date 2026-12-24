import 'package:flutter/material.dart';

import '../models/ar_model.dart';
import '../repositories/model_repository.dart';
import '../repositories/repository_exception.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final ModelRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ArModel> _models = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final models = await widget.repository.getAll();
      if (!mounted) return;
      setState(() {
        _models = models;
        _loading = false;
      });
    } on RepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Не удалось загрузить каталог: ${error.message}';
        _loading = false;
      });
    }
  }

  Widget _buildContents() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadCatalog,
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }
    if (_models.isEmpty) {
      return const Center(child: Text('Каталог пуст'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _models.length,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (context, index) {
        final model = _models[index];
        return ListTile(
          leading: SizedBox(
            width: 72,
            height: 56,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                model.previewPath,
                fit: BoxFit.cover,
                semanticLabel: 'Превью: ${model.title}',
                errorBuilder: (_, _, _) => const Icon(
                  Icons.image_not_supported_outlined,
                  semanticLabel: 'Изображение недоступно',
                ),
              ),
            ),
          ),
          title: Text(model.title),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AR Catalog')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildContents()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Сканировать QR'),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Камера будет подключена в ЛР7'),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
