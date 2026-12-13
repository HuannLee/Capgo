import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';

/// Hướng dẫn luật chơi & cách tính điểm Minigame.
class GameRulesScreen extends StatelessWidget {
  const GameRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Luật chơi Minigame',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _RuleCard(
            icon: Icons.close_rounded,
            title: '1. Cờ Caro (XO) · 3 × 3',
            rules: const [
              'Hai người lần lượt đặt quân X hoặc O vào lưới 3×3.',
              'Người tạo được 3 quân liên tiếp theo hàng ngang, hàng dọc hoặc đường chéo sẽ thắng.',
              'Có 2 chế độ: Với máy (Dễ / Vừa / Khó dùng thuật toán Minimax) hoặc 2 người cùng máy.',
              'Điểm thưởng dựa theo độ khó, tốc độ thắng và số nước đi tiết kiệm.',
            ],
            ctaLabel: 'Chơi Cờ Caro ngay',
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            primary: primary,
            primaryOnFill: primaryOnFill,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            onPlay: () => context.push('/games/xo'),
          ),
          const SizedBox(height: 14),
          _RuleCard(
            icon: Icons.grid_on_rounded,
            title: '2. Xếp hình trượt (Sliding Puzzle)',
            rules: const [
              'Chạm vào ô số liền kề ô trống để trượt ô đó vào vị trí trống.',
              'Sắp xếp các số tăng dần từ trái sang phải, trên xuống dưới, ô trống ở góc phải dưới.',
              'Hỗ trợ 3 kích thước: 3×3 (Dễ), 4×4 (Vừa), 5×5 (Khó) — luôn kiểm tra tính giải được trước khi bắt đầu.',
              'Hỗ trợ nút Tạm dừng (đồng hồ đứng lại và ẩn bàn cờ) và tự động lưu kỷ lục lên BXH.',
            ],
            ctaLabel: 'Chơi Xếp hình trượt ngay',
            surface: surface,
            softFill: softFill,
            borderColor: borderColor,
            primary: primary,
            primaryOnFill: primaryOnFill,
            textPrimary: textPrimary,
            secondaryText: secondaryText,
            onPlay: () => context.push('/games/puzzle'),
          ),
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> rules;
  final String ctaLabel;
  final Color surface;
  final Color softFill;
  final Color borderColor;
  final Color primary;
  final Color primaryOnFill;
  final Color textPrimary;
  final Color secondaryText;
  final VoidCallback onPlay;

  const _RuleCard({
    required this.icon,
    required this.title,
    required this.rules,
    required this.ctaLabel,
    required this.surface,
    required this.softFill,
    required this.borderColor,
    required this.primary,
    required this.primaryOnFill,
    required this.textPrimary,
    required this.secondaryText,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor, width: 0.8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < rules.length; i++) ...[
            Padding(
              padding: EdgeInsets.only(bottom: i == rules.length - 1 ? 0 : 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 7, right: 10),
                    decoration: BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rules[i],
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.48,
                        color: secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onPlay,
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: primaryOnFill,
                minimumSize: const Size(double.infinity, 46),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: Text(
                ctaLabel,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}