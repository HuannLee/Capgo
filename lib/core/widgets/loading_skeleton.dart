import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class LoadingSkeleton extends StatelessWidget {
  final double height;
  final double width;
  final double radius;

  const LoadingSkeleton({
    super.key,
    this.height = 16,
    this.width = double.infinity,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
