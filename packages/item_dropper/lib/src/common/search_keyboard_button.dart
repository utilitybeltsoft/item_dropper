import 'package:material_ui/material_ui.dart';

import 'item_dropper_localizations.dart';

/// Theme-aware optional-search control; it owns no dropdown state.
class SearchKeyboardButton extends StatelessWidget {
  const SearchKeyboardButton({
    super.key,
    required this.size,
    required this.enabled,
    required this.active,
    required this.localizations,
    required this.onActivate,
    required this.onDismiss,
  });
  final double size;
  final bool enabled;
  final bool active;
  final ItemDropperLocalizations localizations;
  final VoidCallback onActivate;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final inset = size < 32 ? (size - 20) / 2 : 6.0;
    final color = Theme.of(context).colorScheme.onSurface;
    final indicatorColor = enabled ? color : color.withValues(alpha: 0.38);
    return Stack(
      children: [
        IconButton(
          tooltip: active
              ? localizations.hideSearchKeyboard
              : localizations.activateSearch,
          constraints: BoxConstraints.tightFor(width: size, height: size),
          padding: EdgeInsets.all(inset),
          iconSize: 20,
          visualDensity: VisualDensity.standard,
          style: IconButton.styleFrom(
            fixedSize: Size.square(size),
            minimumSize: Size.square(size),
            maximumSize: Size.square(size),
            padding: EdgeInsets.all(inset),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: const CircleBorder(),
            side: BorderSide.none,
          ),
          icon: const SizedBox.square(
            dimension: 20,
            child: Icon(Icons.keyboard_outlined, size: 18),
          ),
          onPressed: enabled ? (active ? onDismiss : onActivate) : null,
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              key: const ValueKey('itemDropperKeyboardIndicator'),
              painter: _KeyboardIndicatorPainter(
                indicatorColor,
                prohibited: !active,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Draws the circle and optional slash independently of the host button theme.
class _KeyboardIndicatorPainter extends CustomPainter {
  final Color color;
  final bool prohibited;

  const _KeyboardIndicatorPainter(this.color, {required this.prohibited});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 0.5;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius, paint);
    if (prohibited) {
      final offset = radius * 0.7071067811865476;
      canvas.drawLine(
        center - Offset(offset, offset),
        center + Offset(offset, offset),
        paint
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_KeyboardIndicatorPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.prohibited != prohibited;
}
