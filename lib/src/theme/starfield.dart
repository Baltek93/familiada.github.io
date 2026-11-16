import 'dart:math';

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Gwiezdne tło rysowane w kodzie (bez obrazków — działa offline).
/// Gwiazdy są losowane z tym samym ziarnem, więc tło wygląda tak samo
/// w obu oknach i po każdym odświeżeniu.
class Starfield extends StatelessWidget {
  const Starfield({super.key, this.background, this.child});

  final Color? background;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _StarfieldPainter(background ?? CosmicColors.space),
      child: child ?? const SizedBox.expand(),
    );
  }
}

/// Tło ekranu zależne od motywu: gwiazdy albo zwykły kolor.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({super.key, required this.color, required this.child});

  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (palette.starfield) {
      return Starfield(background: color, child: child);
    }
    return ColoredBox(
      color: color ?? Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }
}

class _Star {
  const _Star(this.x, this.y, this.radius, this.opacity, this.color);
  final double x, y, radius, opacity;
  final Color color;
}

class _StarfieldPainter extends CustomPainter {
  _StarfieldPainter(this.background);

  final Color background;

  static final List<_Star> _stars = () {
    final random = Random(42);
    const tints = [Colors.white, Color(0xFFBFDFFF), Color(0xFFE3D4FF)];
    return List.generate(260, (_) {
      final big = random.nextDouble() < 0.06;
      return _Star(
        random.nextDouble(),
        random.nextDouble(),
        big ? 1.4 + random.nextDouble() : 0.4 + random.nextDouble() * 0.8,
        0.35 + random.nextDouble() * 0.65,
        tints[random.nextInt(tints.length)],
      );
    });
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = background);

    // Mgławice.
    void nebula(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    final s = size.shortestSide;
    nebula(Offset(size.width * 0.15, size.height * 0.2), s * 0.7,
        CosmicColors.violet.withValues(alpha: 0.22));
    nebula(Offset(size.width * 0.9, size.height * 0.85), s * 0.8,
        CosmicColors.magenta.withValues(alpha: 0.12));
    nebula(Offset(size.width * 0.75, size.height * 0.1), s * 0.5,
        CosmicColors.cyan.withValues(alpha: 0.10));

    final paint = Paint();
    for (final star in _stars) {
      final center = Offset(star.x * size.width, star.y * size.height);
      paint.color = star.color.withValues(alpha: star.opacity);
      canvas.drawCircle(center, star.radius, paint);
      if (star.radius > 1.4) {
        paint.color = star.color.withValues(alpha: star.opacity * 0.25);
        canvas.drawCircle(center, star.radius * 3, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter oldDelegate) =>
      oldDelegate.background != background;
}
