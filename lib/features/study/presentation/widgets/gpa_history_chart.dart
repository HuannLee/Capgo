import 'package:flutter/material.dart';

class GpaHistoryChart extends StatelessWidget {
  const GpaHistoryChart({
    super.key,
    required this.points,
    required this.target,
  });

  final List<double?> points;
  final double target;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: 'Biểu đồ GPA theo học kỳ, thang điểm 0 đến 4',
          child: CustomPaint(
            size: const Size(double.infinity, 152),
            painter: _GpaHistoryPainter(
              points,
              target,
              colors,
              theme.textTheme.labelSmall!.copyWith(color: colors.onSurface),
              MediaQuery.textScalerOf(context),
              Directionality.of(context),
            ),
          ),
        ),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '● ',
                    style: TextStyle(color: colors.primary),
                  ),
                  const TextSpan(text: 'GPA học kỳ'),
                ],
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '┄ ',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  TextSpan(text: 'Mục tiêu ${target.toStringAsFixed(2)}'),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GpaHistoryPainter extends CustomPainter {
  const _GpaHistoryPainter(
    this.points,
    this.target,
    this.colors,
    this.labelStyle,
    this.textScaler,
    this.direction,
  );

  final List<double?> points;
  final double target;
  final ColorScheme colors;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final labels = [
      for (var tick = 0; tick <= 4; tick++)
        TextPainter(
          text: TextSpan(text: '$tick', style: labelStyle),
          textScaler: textScaler,
          textDirection: direction,
        )..layout(),
    ];
    final labelWidth = labels
        .map((label) => label.width)
        .reduce((a, b) => a > b ? a : b);
    final inset = labels.first.height / 2 + 4;
    final plot = Rect.fromLTRB(
      labelWidth + 10,
      inset,
      size.width - 8,
      size.height - inset,
    );
    double y(double value) => plot.bottom - plot.height * value / 4;
    final grid = Paint()..color = colors.outlineVariant;
    for (final (tick, label) in labels.indexed) {
      final dy = y(tick.toDouble());
      canvas.drawLine(Offset(plot.left, dy), Offset(plot.right, dy), grid);
      label.paint(
        canvas,
        Offset(labelWidth - label.width, dy - label.height / 2),
      );
      label.dispose();
    }
    final targetY = y(target);
    final targetLine = Paint()
      ..color = colors.onSurfaceVariant
      ..strokeWidth = 2;
    for (var x = plot.left; x < plot.right; x += 10) {
      canvas.drawLine(
        Offset(x, targetY),
        Offset((x + 5).clamp(x, plot.right), targetY),
        targetLine,
      );
    }
    final series = Paint()
      ..color = colors.primary
      ..strokeWidth = 3;
    Offset? previous;
    for (final (index, point) in points.indexed) {
      if (point == null) {
        previous = null;
        continue;
      }
      final x = points.length == 1
          ? plot.center.dx
          : plot.left + plot.width * index / (points.length - 1);
      final next = Offset(x, y(point));
      if (previous != null) canvas.drawLine(previous, next, series);
      canvas.drawCircle(next, 4, series);
      previous = next;
    }
  }

  @override
  bool shouldRepaint(_GpaHistoryPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.target != target ||
      oldDelegate.colors != colors ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.textScaler != textScaler ||
      oldDelegate.direction != direction;
}
