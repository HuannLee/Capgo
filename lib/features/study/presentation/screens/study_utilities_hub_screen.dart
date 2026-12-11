import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';

/// Màn hình 05.01 - Tổng quan tiện ích học tập & Tài chính (tab Tiện ích).
class StudyUtilitiesHubScreen extends StatelessWidget {
  const StudyUtilitiesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tiện ích sinh viên')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Những việc quan trọng, trong một nơi.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          PaperCard(
            backgroundColor: AppColors.bgWarm,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(value: '3', label: 'Lịch hẹn'),
                _StatItem(value: '2', label: 'Deadline gần'),
                _StatItem(value: '3.20', label: 'GPA tích lũy'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Không gian học tập',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.calendar_today_outlined,
            title: 'Lịch học & Thời khóa biểu',
            subtitle: 'Hôm nay có 3 lịch hẹn',
            onTap: () {},
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.event_note_outlined,
            title: 'Kế hoạch học kỳ',
            subtitle: 'Tạo và xem danh sách học kỳ',
            onTap: () => context.push('/utilities/semesters'),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.assignment_outlined,
            title: 'Deadline & bài tập',
            subtitle: '2 bài tập sắp đến hạn',
            onTap: () {},
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.school_outlined,
            title: 'Điểm số & GPA',
            subtitle: 'Mục tiêu tích lũy: 3.30',
            onTap: () {},
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.document_scanner_outlined,
            title: 'Pomodoro, Flashcard, PDF & OCR AI',
            subtitle: 'Quét chữ trực tiếp trên thiết bị (Google ML Kit)',
            onTap: () {},
          ),
          const SizedBox(height: 16),
          const Text(
            'Tài chính sinh viên',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _UtilityTile(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Quản lý thu chi & Quét hóa đơn OCR',
            subtitle: 'Số dư hiện tại: 1.500.000 đ · Hạn mức & Quỹ nhóm',
            onTap: () => context.push('/finance'),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _UtilityTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _UtilityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bgSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textHint),
        ],
      ),
    );
  }
}
