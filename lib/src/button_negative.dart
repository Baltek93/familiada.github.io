import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

class ButtonNegative extends StatelessWidget {
  /// Gdy null — sam wskaźnik X (plansza tylko do wyświetlania).
  final VoidCallback? onPressed;
  final bool isShowX;
  final double width;
  final double height;

  ButtonNegative({
    required this.onPressed,
    required this.isShowX,
    this.width = 100,
    this.height = 100,
  });
  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final label = Text(
      isShowX ? "X" : "",
      style: TextStyle(
        fontSize: 50,
        color: onPressed == null ? palette.errorX : null,
        fontWeight: onPressed == null ? FontWeight.bold : null,
        shadows: onPressed == null && palette.boardGlow != null
            ? [Shadow(color: palette.errorX, blurRadius: 18)]
            : null,
      ),
    );
    return SizedBox(
      width: width,
      height: height,
      child: onPressed == null
          ? DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: palette.errorBoxBorder, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: label),
            )
          : ElevatedButton(
              onPressed: onPressed,
              child: label,
            ),
    );
  }
}
