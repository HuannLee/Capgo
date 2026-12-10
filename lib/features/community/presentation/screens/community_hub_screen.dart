import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';

/// Màn hình 04.01 - Khám phá cộng đồng & Đời sống học đường.
class CommunityHubScreen extends StatelessWidget {
  const CommunityHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cộng đồng & Đời sống')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text(
            'Bạn muốn cùng ai học điều mới?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 12),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cộng đồng Thiết kế sáng tạo',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('326 thành viên · 18 bài viết tuần này',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
                SizedBox(height: 8),
                Text(
                    'Cùng thực hành UI/UX, góp ý portfolio và chia sẻ ý tưởng.'),
              ],
            ),
          ),
          SizedBox(height: 10),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Workshop Flutter cơ bản · 24/10',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('14:00 · Hội trường A · Vé QR Code miễn phí',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.primary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
