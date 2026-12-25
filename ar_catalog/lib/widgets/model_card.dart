import 'package:flutter/material.dart';

import '../models/ar_model.dart';
import 'model_preview.dart';

class ModelCard extends StatefulWidget {
  const ModelCard({super.key, required this.model, required this.onSelected});

  final ArModel model;
  final ValueChanged<ArModel> onSelected;

  @override
  State<ModelCard> createState() => _ModelCardState();
}

class _ModelCardState extends State<ModelCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (mounted && value != _pressed) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final model = widget.model;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: _pressed ? colors.surface : colors.surfaceContainer,
          borderRadius: BorderRadius.circular(22),
        ),
        foregroundDecoration: BoxDecoration(
          border: Border.all(
            color: _pressed ? colors.primary : colors.outlineVariant,
            width: _pressed ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Semantics(
            button: true,
            label: 'Открыть модель: ${model.title}',
            child: InkWell(
              onHighlightChanged: _setPressed,
              onTap: () => widget.onSelected(model),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 2 / 1,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ModelPreview(model: model),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            left: 8,
                            child: IgnorePointer(
                              child: ExcludeSemantics(
                                excluding: !_pressed,
                                child: AnimatedOpacity(
                                  duration: duration,
                                  curve: Curves.easeOut,
                                  opacity: _pressed ? 1 : 0,
                                  child: Align(
                                    alignment: Alignment.bottomRight,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: colors.primary,
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        child: Text(
                                          'Открыть модель',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                color: colors.onPrimary,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                model.title,
                                style: theme.textTheme.titleLarge,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 15,
                              color: colors.secondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          model.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
