import 'package:flutter/material.dart';

import '../models/ar_model.dart';

String modelHeroTag(int id) => 'model-preview-$id';

/// Общее изображение для каталога и экрана модели.
class ModelPreview extends StatelessWidget {
  const ModelPreview({super.key, required this.model});

  final ArModel model;

  @override
  Widget build(BuildContext context) {
    return HeroMode(
      enabled: !MediaQuery.disableAnimationsOf(context),
      child: Hero(
        tag: modelHeroTag(model.id),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: AspectRatio(
            aspectRatio: 2 / 1,
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: Image.asset(
                model.previewPath,
                fit: BoxFit.contain,
                semanticLabel: 'Превью: ${model.title}',
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    semanticLabel: 'Изображение недоступно',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
