import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';

/// Màn hình 07.03 - Hướng dẫn luật chơi & cách tính điểm Minigame.
class GameRulesScreen extends StatelessWidget {
  const GameRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Luật chơi Minigame')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.close_rounded,
                      color: isDark ? AppColors.darkPrimary : AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '1. Cờ Caro (XO) · 3 × 3',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '• Hai người lần lượt đặt quân X hoặc O vào lưới 3×3.\n'
                  '• Người tạo được 3 quân liên tiếp theo hàng ngang, hàng dọc hoặc đường chéo sẽ thắng.\n'
                  '• Có 2 chế độ: Với máy (Dễ / Vừa / Khó dùng thuật toán Minimax) hoặc 2 người cùng máy.\n'
                  '• Điểm thưởng dựa theo độ khó, tốc độ thắng và số nước đi tiết kiệm.',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => context.push('/games/xo'),
                  child: const Text('Chơi Cờ Caro ngay'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.grid_on_rounded,
                      color: isDark ? AppColors.darkPrimary : AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '2. Xếp hình trượt (Sliding Puzzle)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '• Chạm vào ô số liền kề ô trống để trượt ô đó vào vị trí trống.\n'
                  '• Sắp xếp các số tăng dần từ trái sang phải, trên xuống dưới, ô trống ở góc phải dưới.\n'
                  '• Hỗ trợ 3 kích thước: 3×3 (Dễ), 4×4 (Vừa), 5×5 (Khó) — luôn kiểm tra tính giải được trước khi bắt đầu.\n'
                  '• Hỗ trợ nút Tạm dừng (đồng hồ đứng lại và ẩn bàn cờ) và tự động lưu kỷ lục lên BXH.',
                  style: TextStyle(fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => context.push('/games/puzzle'),
                  child: const Text('Chơi Xếp hình trượt ngay'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
