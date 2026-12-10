import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/paper_card.dart';

/// Màn hình 09.00 - 09.06: Bộ tình huống kiểm thử (Validation, Empty, Skeleton & Confirmation states).
class TestingStatesScreen extends StatefulWidget {
  const TestingStatesScreen({super.key});

  @override
  State<TestingStatesScreen> createState() => _TestingStatesScreenState();
}

class _TestingStatesScreenState extends State<TestingStatesScreen> {
  final _eventTitleCtrl = TextEditingController();
  final _txAmountCtrl = TextEditingController();
  String? _eventError;
  String? _txError;

  @override
  void dispose() {
    _eventTitleCtrl.dispose();
    _txAmountCtrl.dispose();
    super.dispose();
  }

  void _showConfirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Đã kiểm thử hành động: $confirmLabel')),
              );
            },
            child: Text(
              confirmLabel,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tình huống kiểm thử (09)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Loading Skeleton mẫu:',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const LoadingSkeleton(height: 18, width: 220),
          const SizedBox(height: 8),
          const LoadingSkeleton(height: 54),
          const SizedBox(height: 12),
          PaperCard(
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
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '09.01 — Kiểm thử thông báo đăng nhập sai',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Email hoặc mật khẩu chưa chính xác. Vui lòng kiểm tra lại.',
                  style: TextStyle(color: AppColors.danger, fontSize: 13),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Đã hiển thị lỗi xác thực thân thiện tiếng Việt (09.01).',
                      ),
                    ),
                  ),
                  child: const Text('Mô phỏng thông báo lỗi đăng nhập'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '09.03 — Kiểm thử tạo sự kiện thiếu tiêu đề',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _eventTitleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Tiêu đề sự kiện',
                    errorText: _eventError,
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _eventError = _eventTitleCtrl.text.trim().isEmpty
                          ? 'Vui lòng nhập tiêu đề sự kiện trước khi lưu.'
                          : null;
                    });
                  },
                  child: const Text('Kiểm tra Validation sự kiện'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '09.04 — Kiểm thử giao dịch số tiền <= 0',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _txAmountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Số tiền VND',
                    errorText: _txError,
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () {
                    final v = int.tryParse(_txAmountCtrl.text.trim()) ?? 0;
                    setState(() {
                      _txError = v <= 0
                          ? 'Số tiền giao dịch phải lớn hơn 0 đ.'
                          : null;
                    });
                  },
                  child: const Text('Kiểm tra Validation số tiền'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '09.02 / 09.05 / 09.06 — Hộp thoại xác nhận & Đồng bộ LWW',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (sl.isRegistered<SyncEngine>())
                  FutureBuilder<int>(
                    future: sl<SyncEngine>().getPendingCount(),
                    builder: (_, snap) => Text(
                      'Hàng đợi Offline LWW: ${snap.data ?? 0} bản ghi chưa đồng bộ',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _showConfirmDialog(
                        title: 'Bài viết còn trống (09.02)',
                        message:
                            'Vui lòng nhập nội dung hoặc đính kèm ít nhất 1 ảnh.',
                        confirmLabel: 'Đã hiểu',
                      ),
                      child: const Text('Bài viết trống (09.02)'),
                    ),
                    OutlinedButton(
                      onPressed: () => _showConfirmDialog(
                        title: 'Xóa dữ liệu? (09.05)',
                        message:
                            'Dữ liệu sẽ được xóa khỏi SQLite và đồng bộ xóa lên máy chủ.',
                        confirmLabel: 'Xóa dữ liệu',
                      ),
                      child: const Text('Xóa dữ liệu (09.05)'),
                    ),
                    OutlinedButton(
                      onPressed: () => _showConfirmDialog(
                        title: 'Đăng xuất? (09.06)',
                        message:
                            'Dữ liệu offline chưa đồng bộ sẽ được giữ an toàn trên máy.',
                        confirmLabel: 'Đăng xuất',
                      ),
                      child: const Text('Đăng xuất (09.06)'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
