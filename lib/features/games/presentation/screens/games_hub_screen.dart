import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';

/// Màn hình 07.01 - Trung tâm giải trí sinh viên.
class GamesHubScreen extends StatelessWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Giải trí')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text(
            'Một khoảng nghỉ nhỏ cho ngày học dài.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          SizedBox(height: 14),
          PaperCard(
            backgroundColor: AppColors.bgWarm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CHẬM LẠI MỘT CHÚT · 5 phút thư giãn',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary)),
                SizedBox(height: 6),
                Text('Your break. Your pace.',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          SizedBox(height: 16),
          PaperCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.bgSoft,
                child: Icon(Icons.close, color: AppColors.primary),
              ),
              title: Text('Cờ Caro (XO) · 3 × 3',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Đấu trí cùng máy (Dễ/Vừa/Khó) hoặc 2 người'),
              trailing: Icon(Icons.play_arrow_rounded, color: AppColors.primary),
            ),
          ),
          SizedBox(height: 10),
          PaperCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.bgSoft,
                child: Icon(Icons.grid_on, color: AppColors.primary),
              ),
              title: Text('Xếp hình trượt (Sliding Puzzle)',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Trượt các ô số 3×3, 4×4, 5×5 & Bảng xếp hạng'),
              trailing: Icon(Icons.play_arrow_rounded, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
