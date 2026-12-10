import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';

abstract final class FinanceCategoryStyle {
  static IconData iconFor(String category) {
    return switch (category) {
      'Ăn uống' => Icons.restaurant_outlined,
      'Nhà trọ' => Icons.home_work_outlined,
      'Học phí' => Icons.school_outlined,
      'Giải trí' => Icons.sports_esports_outlined,
      'Di chuyển' => Icons.directions_bus_outlined,
      'Mua sắm' => Icons.shopping_bag_outlined,
      'Sức khỏe' => Icons.favorite_border,
      'Thu nhập' => Icons.payments_outlined,
      _ => Icons.receipt_long_outlined,
    };
  }

  static Color colorFor(String category) {
    return switch (category) {
      'Ăn uống' => AppColors.primary,
      'Nhà trọ' => AppColors.warmSand,
      'Học phí' => AppColors.success,
      'Giải trí' => AppColors.danger,
      'Di chuyển' => const Color(0xFF8C7A6B),
      'Mua sắm' => const Color(0xFFC49A6C),
      'Sức khỏe' => AppColors.sage,
      'Thu nhập' => AppColors.success,
      _ => AppColors.textSecondary,
    };
  }
}

/// Biểu đồ Donut chi tiêu theo danh mục vẽ bằng CustomPainter (chuẩn 60fps).
class ExpenseDonutChart extends StatelessWidget {
  final List<CategoryBreakdownItem> items;
  final int totalExpense;

  const ExpenseDonutChart({
    super.key,
    required this.items,
    required this.totalExpense,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (items.isEmpty || totalExpense <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Chưa có chi tiêu trong tháng để vẽ biểu đồ.',
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 176,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(164, 164),
                painter: _DonutPainter(
                  items: items,
                  trackColor:
                      isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tổng chi',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    FinanceCalculator.formatVnd(totalExpense),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final item in items.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: FinanceCategoryStyle.colorFor(item.category),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.category,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${(item.ratio * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  FinanceCalculator.formatVnd(item.amount),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<CategoryBreakdownItem> items;
  final Color trackColor;

  _DonutPainter({required this.items, required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 22.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, math.pi * 2, false, bgPaint);

    var startAngle = -math.pi / 2;
    const gapRadians = 0.04;
    for (final item in items) {
      final fullSweep = item.ratio * math.pi * 2;
      final sweep = math.max(0.02, fullSweep - (items.length > 1 ? gapRadians : 0));
      final paint = Paint()
        ..color = FinanceCategoryStyle.colorFor(item.category)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += fullSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.items != items || oldDelegate.trackColor != trackColor;
}

/// Biểu đồ cột xu hướng Thu / Chi bằng CustomPainter cho màn Báo cáo (06.10).
class FinanceTrendBarChart extends StatelessWidget {
  final List<ReportPeriodBucket> buckets;

  const FinanceTrendBarChart({super.key, required this.buckets});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (buckets.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _LegendDot(
              color: AppColors.success,
              label: 'Thu',
              isDark: isDark,
            ),
            const SizedBox(width: 14),
            _LegendDot(
              color: AppColors.primary,
              label: 'Chi',
              isDark: isDark,
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 170,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendBarPainter(
              buckets: buckets,
              gridColor: isDark ? AppColors.darkBorder : AppColors.border,
              labelColor: isDark
                  ? AppColors.darkTextSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool isDark;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _TrendBarPainter extends CustomPainter {
  final List<ReportPeriodBucket> buckets;
  final Color gridColor;
  final Color labelColor;

  _TrendBarPainter({
    required this.buckets,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bottomLabelHeight = 22.0;
    const topPad = 8.0;
    final chartHeight = size.height - bottomLabelHeight - topPad;
    if (chartHeight <= 0 || buckets.isEmpty) return;

    var maxValue = 1;
    for (final b in buckets) {
      if (b.income > maxValue) maxValue = b.income;
      if (b.expense > maxValue) maxValue = b.expense;
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.8;

    for (var i = 0; i <= 3; i++) {
      final y = topPad + (chartHeight / 3) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final incomePaint = Paint()..color = AppColors.success;
    final expensePaint = Paint()..color = AppColors.primary;

    final groupWidth = size.width / buckets.length;
    final barWidth = math.min(14.0, groupWidth * 0.28);

    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final centerX = groupWidth * i + groupWidth / 2;

      final incomeHeight =
          b.income <= 0 ? 2.0 : (b.income / maxValue) * chartHeight;
      final expenseHeight =
          b.expense <= 0 ? 2.0 : (b.expense / maxValue) * chartHeight;

      final incomeRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          centerX - barWidth - 2,
          topPad + chartHeight - incomeHeight,
          barWidth,
          incomeHeight,
        ),
        const Radius.circular(4),
      );
      final expenseRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          centerX + 2,
          topPad + chartHeight - expenseHeight,
          barWidth,
          expenseHeight,
        ),
        const Radius.circular(4),
      );

      canvas.drawRRect(incomeRect, incomePaint);
      canvas.drawRRect(expenseRect, expensePaint);

      final tp = TextPainter(
        text: TextSpan(
          text: b.label,
          style: TextStyle(fontSize: 11, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(centerX - tp.width / 2, topPad + chartHeight + 5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendBarPainter oldDelegate) =>
      oldDelegate.buckets != buckets || oldDelegate.gridColor != gridColor;
}
