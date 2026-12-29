import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../models/ar_model.dart';

typedef ModelViewerBuilder = Widget Function(
  ModelViewRequest request,
  ValueChanged<String> onEvent,
);

class ModelViewRequest {
  const ModelViewRequest({
    required this.model,
    required this.source,
    required this.channel,
    required this.arEnabled,
  });
  final ArModel model;
  final String source;
  final String channel;
  final bool arEnabled;
  String get scale => '${model.scale} ${model.scale} ${model.scale}';
}

/// Только фиксированные события DOM; ни QR, ни текст SQLite не исполняются как JS.
Widget buildInteractiveViewer(
  ModelViewRequest request,
  ValueChanged<String> onEvent,
) {
  final channels = {
    JavascriptChannel(
      request.channel,
      onMessageReceived: (message) => onEvent(message.message),
    ),
  };
  final bridge =
      '''
(() => {
  const install = () => {
    const viewer = document.getElementById('catalog-model');
    if (!viewer || viewer.dataset.catalogBridge === 'true') return;
    viewer.dataset.catalogBridge = 'true';
    const send = (value) => window['${request.channel}']?.postMessage(value);
    const availability = () => send(viewer.canActivateAR ? 'ar-available' : 'ar-unavailable');
    const ready = () => { send('ready'); setTimeout(availability, 700); setTimeout(availability, 1800); };
    viewer.addEventListener('load', ready);
    viewer.addEventListener('error', () => send('error'));
    viewer.addEventListener('ar-status', (event) => {
      const states = ['not-presenting', 'session-started', 'object-placed', 'failed'];
      if (states.includes(event.detail.status)) send('ar-' + event.detail.status);
    });
    customElements.whenDefined('model-viewer').then(() => { if (viewer.loaded) ready(); });
  };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', install, {once: true});
  else install();
})();
''';
  return ModelViewer(
    id: 'catalog-model',
    src: request.source,
    alt: request.model.title,
    backgroundColor: const Color(0xFFF3ECE2),
    loading: Loading.eager,
    cameraControls: true,
    touchAction: TouchAction.none,
    autoRotate: false,
    scale: request.scale,
    shadowIntensity: 0.8,
    ar: request.arEnabled,
    arModes: request.arEnabled ? const ['scene-viewer'] : null,
    arPlacement: ArPlacement.floor,
    arScale: ArScale.fixed,
    innerModelViewerHtml: request.arEnabled
        ? '<button slot="ar-button" id="catalog-ar">Открыть AR</button>'
        : null,
    relatedCss: '#catalog-ar { position:absolute; bottom:16px; right:16px; border:0; border-radius:24px; background:#531B24; color:#F3ECE2; padding:12px 18px; font:600 14px sans-serif; }',
    relatedJs: bridge,
    javascriptChannels: channels,
    debugLogging: false,
  );
}
