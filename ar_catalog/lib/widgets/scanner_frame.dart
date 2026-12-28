import 'package:flutter/material.dart';

/// Декоративная рамка ожидания — не выполняет распознавание.
class ScannerFrame extends StatefulWidget {
  const ScannerFrame({super.key, required this.active, this.overlay = false});

  final bool active;
  final bool overlay;

  @override
  State<ScannerFrame> createState() => _ScannerFrameState();
}

class _ScannerFrameState extends State<ScannerFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late final Animation<double> _linePosition;
  bool _motionAllowed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
      value: 0.5,
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _linePosition = Tween<double>(begin: -0.75, end: 0.75).animate(_curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed =
        TickerMode.of(context) && !MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant ScannerFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _syncAnimation();
  }

  void _syncAnimation() {
    if (widget.active && _motionAllowed) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.overlay
                  ? Colors.transparent
                  : colors.surfaceContainer,
              border: Border.all(color: colors.primary, width: 2),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: AnimatedBuilder(
                animation: _linePosition,
                child: widget.overlay
                    ? const SizedBox.expand()
                    : Center(
                        child: Icon(
                          Icons.qr_code_scanner,
                          size: 80,
                          color: colors.secondary.withValues(alpha: 0.55),
                        ),
                      ),
                builder: (context, child) => Stack(
                  fit: StackFit.expand,
                  children: [
                    child!,
                    Align(
                      key: const ValueKey('scanner-line'),
                      alignment: Alignment(0, _linePosition.value),
                      child: FractionallySizedBox(
                        widthFactor: 0.9,
                        child: Container(
                          height: 2,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
