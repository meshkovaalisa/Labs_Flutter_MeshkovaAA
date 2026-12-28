import 'package:flutter/material.dart';

import '../models/ar_model.dart';
import '../repositories/model_repository.dart';
import '../repositories/repository_exception.dart';
import '../services/scanner_camera.dart';
import '../widgets/catalog_model_dialog.dart';
import '../widgets/model_card.dart';
import 'ar_screen.dart';
import 'scanner_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository, this.cameraFactory});

  final ModelRepository repository;
  final ScannerCameraFactory? cameraFactory;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ArModel> _models = [];
  bool _loading = true;
  String? _error;
  bool _openingRoute = false;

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

  Future<void> _runNavigation(Future<void> Function() action) async {
    if (_openingRoute) return;
    setState(() => _openingRoute = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _openingRoute = false);
    }
  }

  Future<void> _showModel(ArModel model) async {
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => ArScreen(model: model)));
  }

  Future<void> _openModel(ArModel model) =>
      _runNavigation(() => _showModel(model));

  Future<void> _openScanner() => _runNavigation(() async {
    final model = await Navigator.of(context).push<ArModel>(
      MaterialPageRoute(
        builder: (_) => ScannerScreen(
          repository: widget.repository,
          cameraFactory: widget.cameraFactory,
        ),
      ),
    );
    if (!mounted || model == null) return;
    await _showModel(model);
  });

  Future<void> _manageModel(ArModel model, {required bool delete}) =>
      _runNavigation(() async {
        final changed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => CatalogModelDialog(
            model: model,
            repository: widget.repository,
            delete: delete,
          ),
        );
        if (mounted && changed == true) await _loadCatalog();
      });

  Widget _card(int index) {
    final model = _models[index];
    return ModelCard(
      key: ValueKey(model.id),
      model: model,
      onSelected: _openModel,
    );
  }

  Widget _buildContents() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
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
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return ListView.builder(
            key: const PageStorageKey('catalog-list'),
            padding: const EdgeInsets.all(16),
            itemCount: _models.length,
            itemBuilder: (_, index) => Padding(
              key: ValueKey(_models[index].id),
              padding: const EdgeInsets.only(bottom: 16),
              child: _card(index),
            ),
          );
        }
        const gap = 16.0;
        final available = constraints.maxWidth - 2 * gap;
        final columns = (available / 270).floor().clamp(2, 4).toInt();
        final cardWidth = (available - gap * (columns - 1)) / columns;
        final scaler = MediaQuery.textScalerOf(context);
        // Высота изображения плюс запас для двух строк каждого текста.
        final extent =
            cardWidth / 2 + scaler.scale(28) * 2 + scaler.scale(20) * 2 + 48;
        return GridView.builder(
          key: const PageStorageKey('catalog-grid'),
          padding: const EdgeInsets.all(gap),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: extent,
          ),
          itemCount: _models.length,
          itemBuilder: (_, index) => _card(index),
        );
      },
    );
  }

  Widget _animatedContents(BuildContext context) {
    final stateKey = _loading
        ? 'loading'
        : _error != null
        ? 'error'
        : _models.isEmpty
        ? 'empty'
        : 'success';
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [
          for (final child in previous)
            KeyedSubtree(
              key: child.key,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: HeroMode(
                    enabled: false,
                    child: TickerMode(enabled: false, child: child),
                  ),
                ),
              ),
            ),
          if (current != null) current,
        ],
      ),
      child: SizedBox.expand(key: ValueKey(stateKey), child: _buildContents()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AR Catalog'),
        actions: [
          PopupMenuButton<({ArModel model, bool delete})>(
            tooltip: 'Управление каталогом',
            enabled:
                !_loading &&
                _error == null &&
                _models.isNotEmpty &&
                !_openingRoute,
            icon: const Icon(Icons.edit_note_rounded),
            onSelected: (action) =>
                _manageModel(action.model, delete: action.delete),
            itemBuilder: (_) => [
              for (final model in _models) ...[
                PopupMenuItem(
                  value: (model: model, delete: false),
                  child: Text('Изменить: ${model.title}'),
                ),
                PopupMenuItem(
                  value: (model: model, delete: true),
                  child: Text('Удалить: ${model.title}'),
                ),
              ],
            ],
          ),
          IconButton(
            tooltip: 'Обновить каталог',
            onPressed: _loading ? null : _loadCatalog,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _animatedContents(context)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Сканировать QR'),
                  onPressed: _openingRoute ? null : _openScanner,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
