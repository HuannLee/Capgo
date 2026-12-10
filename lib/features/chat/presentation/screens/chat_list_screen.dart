import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';

/// Màn hình 03.01 - Danh sách tin nhắn (khung khởi tạo cho Luồng A).
class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tin nhắn'),
        actions: [
          IconButton(
            tooltip: 'Khám phá bạn học & cộng đồng',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => context.push('/community'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text(
            'Những cuộc trò chuyện gần gũi.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          SizedBox(height: 12),
          PaperCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.bgWarm,
                child: Icon(Icons.groups_outlined, color: AppColors.primary),
              ),
              title: Text('Nhóm UI/UX',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Linh: Mình gửi prototype nhé.'),
              trailing: Text('09:20',
                  style: TextStyle(fontSize: 11, color: AppColors.textHint)),
            ),
          ),
          SizedBox(height: 10),
          PaperCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.successSurface,
                child: Text('MA',
                    style: TextStyle(
                        color: AppColors.success, fontWeight: FontWeight.w700)),
              ),
              title: Text('Minh Anh',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Bạn: Mình chọn style Paper & Coffee này nhé.'),
              trailing: Text('09:16',
                  style: TextStyle(fontSize: 11, color: AppColors.textHint)),
            ),
          ),
        ],
      ),
    );
  }
}
