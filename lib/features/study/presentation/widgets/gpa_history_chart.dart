import 'package:flutter/material.dart';
import 'assignment_ui.dart';

class GpaHistoryChart extends StatelessWidget {
  const GpaHistoryChart({
    super.key,
    required this.points,
    required this.target,
    this.labels = const [],
  });
  final List<double?> points;
  final List<String> labels;
  final double target;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      LayoutBuilder(
        builder: (ctx, c) {
          final minWidth = MediaQuery.textScalerOf(ctx).scale(78);
          final width = (c.maxWidth / points.length).clamp(
            minWidth,
            double.infinity,
          );
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom:
                      target.clamp(0, 4) * 26 +
                      MediaQuery.textScalerOf(ctx).scale(21),
                  child: Divider(height: 1, color: context.muted),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, value) in points.indexed)
                      SizedBox(
                        width: width,
                        child: Column(
                          children: [
                            Text(
                              value?.toStringAsFixed(2) ?? '—',
                              style: strong.copyWith(fontSize: 12),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              height: (value ?? 0) * 26,
                              width: 32,
                              decoration: BoxDecoration(
                                color: i == points.length - 1
                                    ? context.coffee
                                    : context.sage.withValues(alpha: .72),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            Text(
                              i < labels.length ? labels[i] : 'Kỳ ${i + 1}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: context.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      Wrap(
        spacing: 12,
        children: [
          Text(
            '● GPA học kỳ',
            style: TextStyle(color: context.sage, fontSize: 12),
          ),
          Text(
            '─ Mục tiêu ${target.toStringAsFixed(2)}',
            style: TextStyle(color: context.muted, fontSize: 12),
          ),
        ],
      ),
    ],
  );
}
