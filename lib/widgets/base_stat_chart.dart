import 'dart:math' as math;

import 'package:flutter/material.dart';

class BaseStatChart extends StatelessWidget {
  const BaseStatChart({super.key, required this.stats, required this.showBars});

  final List<int> stats;
  final bool showBars;

  static const labels = ['HP', 'Atk', 'Def', 'Sp. Atk', 'Sp. Def', 'Speed'];
  static const _maximum = 255;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (showBars) {
      return Column(
        children: [
          for (var index = 0; index < labels.length; index++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(width: 64, child: Text(labels[index])),
                  Expanded(
                    child: ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: stats[index] / _maximum,
                        minHeight: 9,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 38,
                    child: Text('${stats[index]}', textAlign: TextAlign.end),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    return Semantics(
      image: true,
      label:
          'Base stats. ${[for (var index = 0; index < labels.length; index++) '${labels[index]} ${stats[index]}'].join(', ')}',
      child: SizedBox(
        height: 195,
        width: double.infinity,
        child: CustomPaint(
          painter: _RadarPainter(
            stats: stats,
            lineColor: colors.outline,
            dataColor: colors.primary,
            textStyle: Theme.of(context).textTheme.labelSmall!
                .copyWith(color: colors.onSurface),
            direction: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.stats,
    required this.lineColor,
    required this.dataColor,
    required this.textStyle,
    required this.direction,
  });

  final List<int> stats;
  final Color lineColor;
  final Color dataColor;
  final TextStyle textStyle;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.max(
      0.0,
      math.min(size.width / 2 - 40, size.height / 2 - 23),
    );

    Offset point(int index, double fraction) {
      final angle = -math.pi / 2 + index * math.pi / 3;
      return center +
          Offset(math.cos(angle), math.sin(angle)) * (radius * fraction);
    }

    final grid = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke;
    for (var ring = 1; ring <= 5; ring++) {
      canvas.drawPath(
        Path()
          ..addPolygon([for (var i = 0; i < 6; i++) point(i, ring / 5)], true),
        grid,
      );
    }
    for (var i = 0; i < 6; i++) {
      canvas.drawLine(center, point(i, 1), grid);
    }

    final profile = Path()
      ..addPolygon([
        for (var i = 0; i < 6; i++) point(i, stats[i] / BaseStatChart._maximum),
      ], true);
    canvas.drawPath(profile, Paint()..color = dataColor.withAlpha(72));
    canvas.drawPath(
      profile,
      Paint()
        ..color = dataColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    for (var i = 0; i < 6; i++) {
      final label = TextPainter(
        text: TextSpan(text: BaseStatChart.labels[i], style: textStyle),
        textDirection: direction,
      )..layout();
      final vertex = point(i, 1);
      final x = switch (i) {
        0 || 3 => vertex.dx - label.width / 2,
        1 || 2 => vertex.dx + 6,
        _ => vertex.dx - label.width - 6,
      };
      final y = switch (i) {
        0 => vertex.dy - label.height - 4,
        3 => vertex.dy + 4,
        _ => vertex.dy - label.height / 2,
      };
      label.paint(canvas, Offset(x, y));
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.stats != stats ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.dataColor != dataColor ||
      oldDelegate.textStyle != textStyle ||
      oldDelegate.direction != direction;
}
