import 'package:flutter/material.dart';

import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_skeleton.dart';

/// Màn hình 09.00 - Bộ tình huống kiểm thử (Error, Empty & Confirmation states).
class TestingStatesScreen extends StatelessWidget {
  const TestingStatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tình huống kiểm thử (09)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Loading Skeleton mẫu:',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const LoadingSkeleton(height: 18, width: 220),
            const SizedBox(height: 8),
            const LoadingSkeleton(height: 60),
            const SizedBox(height: 24),
            Expanded(
              child: EmptyStateView(
                icon: Icons.chat_bubble_outline,
                title: 'Chưa có cuộc trò chuyện nào',
                subtitle:
                    'Bắt đầu nhắn tin với bạn cùng lớp CNTT 24A hoặc tạo nhóm học tập mới.',
                actionLabel: 'Thử hộp thoại xác nhận',
                onAction: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Empty State & Validation hoạt động tốt!'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
