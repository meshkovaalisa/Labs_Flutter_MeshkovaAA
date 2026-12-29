import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/ar_model.dart';
import '../services/ar_availability_service.dart';
import '../services/model_source_service.dart';
import '../widgets/interactive_model_viewer.dart';
import '../widgets/model_preview.dart';

enum _ViewPhase { loading, ready, error, unsupported }

class ArScreen extends StatefulWidget {
  const ArScreen({
    super.key,
    required this.model,
    this.sourceService = const ModelSourceService(),
    this.viewerBuilder,
    this.assetLoader,
    this.arAvailabilityCheck,
  });

  final ArModel model;
  final ModelSourceService sourceService;
  final ModelViewerBuilder? viewerBuilder;
  final Future<ByteData> Function(String)? assetLoader;
  final Future<ArAvailability> Function()? arAvailabilityCheck;

  @override
  State<ArScreen> createState() => _ArScreenState();
}

class _ArScreenState extends State<ArScreen> {
  static int _nextChannel = 0;
  int _generation = 0;
  Timer? _timeout;
  ModelViewRequest? _request;
  _ViewPhase _phase = _ViewPhase.loading;
  String? _error;
  String? _arInfo;
  Uri? _remote;
  bool? _arAvailable;
  ArAvailability? _availability;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant ArScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model != widget.model) unawaited(_load());
  }

  bool _current(int generation) => mounted && generation == _generation;

  Future<void> _load({Uri? remote}) async {
    final generation = ++_generation;
    _timeout?.cancel();
    setState(() {
      _request = null;
      _remote = remote;
      _phase = _ViewPhase.loading;
      _error = null;
      _arAvailable = null;
      _availability = null;
      _arInfo = null;
    });
    // На Windows host-тестах нет нативного WebView. Тест может передать двойник.
    if (widget.viewerBuilder == null &&
        !Platform.isAndroid &&
        !Platform.isIOS) {
      setState(() {
        _phase = _ViewPhase.unsupported;
        _availability = ArAvailability.unsupportedPlatform;
      });
      return;
    }
    final model = widget.model;
    try {
      await (widget.assetLoader ?? rootBundle.load)(model.modelPath);
    } catch (_) {
      if (_current(generation)) {
        setState(() {
          _phase = _ViewPhase.error;
          _error = 'Файл модели не найден: ${model.modelPath}';
        });
      }
      return;
    }
    if (!_current(generation)) return;
    ArAvailability availability;
    try {
      availability =
          await (widget.arAvailabilityCheck ??
                  const ArAvailabilityService().check)()
              .timeout(const Duration(seconds: 3));
    } catch (_) {
      availability = ArAvailability.unknown;
    }
    if (!_current(generation)) return;
    setState(() {
      _availability = availability;
      _request = ModelViewRequest(
        model: model,
        source: remote?.toString() ?? model.modelPath,
        channel: 'ArCatalogEvents${++_nextChannel}',
        arEnabled: availability.canTryAr,
      );
    });
    _timeout = Timer(const Duration(seconds: 30), () {
      if (!_current(generation) || _phase != _ViewPhase.loading) return;
      setState(() {
        _phase = _ViewPhase.error;
        _error = _remote == null
            ? 'Просмотрщик не ответил вовремя. Попробуйте ещё раз.'
            : 'Не удалось получить модель по HTTPS. Проверьте сеть или вернитесь к локальному 3D.';
      });
    });
  }

  void _onEvent(int generation, String event) {
    if (!_current(generation)) return;
    if (event.startsWith('ar-') && _availability?.canTryAr != true) return;
    switch (event) {
      case 'ready':
        if (_phase == _ViewPhase.error) return;
        _timeout?.cancel();
        setState(() => _phase = _ViewPhase.ready);
      case 'error':
        _timeout?.cancel();
        setState(() {
          _phase = _ViewPhase.error;
          _error = _remote == null
              ? 'Не удалось прочитать GLB. Проверьте формат файла и повторите.'
              : 'Ошибка загрузки GLB по HTTPS. Проверьте адрес и сеть.';
        });
      case 'ar-available':
        setState(() => _arAvailable = true);
      case 'ar-unavailable':
        setState(() => _arAvailable = false);
      case 'ar-failed':
        setState(
          () => _arInfo = 'AR не запустилась. Проверьте поддержку телефона и сервисы Google; 3D остаётся доступным.',
        );
      case 'ar-session-started':
      case 'ar-object-placed':
      case 'ar-not-presenting':
        // Внешний Scene Viewer не гарантирует обратное событие о размещении.
        setState(
          () => _arInfo = 'Для подтверждения AR проверьте камеру и положение модели на поверхности.',
        );
      default:
        break;
    }
  }

  void _prepareAr() {
    if (_availability?.canTryAr != true) return;
    try {
      final uri = widget.sourceService.remoteUri(widget.model.modelPath);
      if (uri == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'HTTPS-источник не настроен. Можно попробовать AR с локальной моделью.',
            ),
          ),
        );
        return;
      }
      unawaited(_load(remote: uri));
    } on FormatException catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _openWebXr() async {
    try {
      final uri = widget.sourceService.webXrUri(
        widget.model.modelPath,
        title: widget.model.title,
      );
      if (uri == null) {
        throw const FormatException('HTTPS-источник для WebXR не настроен.');
      }
      await const MethodChannel('ar_catalog/webxr')
          .invokeMethod<void>('open', uri.toString());
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Не удалось открыть Chrome.')),
      );
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('WebXR доступен на Android через Chrome.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _generation++;
    _timeout?.cancel();
    super.dispose();
  }

  Widget _modelArea(BuildContext context) {
    final generation = _generation;
    final request = _request;
    final viewer = request != null && _phase != _ViewPhase.error;
    return SizedBox(
      height: 330,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (viewer)
                KeyedSubtree(
                  key: ValueKey(request.channel),
                  child: (widget.viewerBuilder ?? buildInteractiveViewer)(
                    request,
                    (event) => _onEvent(generation, event),
                  ),
                ),
              if (_phase == _ViewPhase.loading)
                const IgnorePointer(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Загрузка 3D-модели…'),
                    ),
                  ),
                ),
              if (_phase == _ViewPhase.error ||
                  _phase == _ViewPhase.unsupported)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.view_in_ar_outlined, size: 42),
                        const SizedBox(height: 12),
                        Text(
                          _error ?? '3D-просмотр доступен на Android или iOS',
                          textAlign: TextAlign.center,
                        ),
                        if (_phase == _ViewPhase.error) ...[
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => _load(remote: _remote),
                            child: const Text('Повторить'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Просмотр модели')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(flex: 2, child: ModelPreview(model: model)),
                const SizedBox(width: 16),
                Expanded(
                  flex: 3,
                  child: Text(
                    model.title,
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(model.description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
            Text(
              'Интерактивный 3D-просмотр',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            _modelArea(context),
            const SizedBox(height: 8),
            Text(
              _remote == null
                  ? 'Локальная модель · вращение и масштаб жестами'
                  : 'HTTPS-модель · тот же объект из каталога',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Дополненная реальность',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _arInfo ??
                          (_arAvailable == false
                              ? 'AR недоступна на этом устройстве. Обычный 3D-просмотр можно использовать дальше.'
                              : _availability?.message ??
                                    (_phase == _ViewPhase.error
                                        ? 'AR недоступна до загрузки модели.'
                                        : 'Проверка доступности AR…')),
                    ),
                    const SizedBox(height: 12),
                    if (_remote == null)
                      OutlinedButton.icon(
                        onPressed:
                            _availability?.canTryAr == true &&
                                _phase == _ViewPhase.ready
                            ? _prepareAr
                            : null,
                        icon: const Icon(Icons.cloud_outlined),
                        label: const Text('Подготовить AR'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => _load(),
                        icon: const Icon(Icons.view_in_ar_outlined),
                        label: const Text('Вернуться к локальному 3D'),
                      ),
                    if (Platform.isAndroid) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _request != null ? _openWebXr : null,
                        icon: const Icon(Icons.open_in_browser),
                        label: const Text('Открыть AR в браузере'),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Альтернатива Scene Viewer: WebXR в Chrome.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
