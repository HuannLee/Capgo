import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';

/// Màn hình 06.01 - Tổng quan tài chính sinh viên (khung khởi tạo cho Luồng C).
class FinanceOverviewScreen extends StatelessWidget {
  const FinanceOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tài chính sinh viên')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            backgroundColor: AppColors.primary,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SỐ DƯ HIỆN TẠI',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.bgWarm)),
                SizedBox(height: 6),
                Text('1.500.000 đ',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Tổng thu: 6.000.000 đ',
                        style: TextStyle(color: AppColors.bgWarm, fontSize: 12)),
                    Text('Tổng chi: 4.500.000 đ',
                        style: TextStyle(color: AppColors.bgWarm, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const PaperCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.bgWarm,
                child: Icon(Icons.restaurant_outlined, color: AppColors.primary),
              ),
              title: Text('Ăn trưa · BẾP NHỎ SINH VIÊN',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('Ăn uống · Hỗ trợ quét OCR hóa đơn VND'),
              trailing: Text('−50.000 đ',
                  style: TextStyle(
                      color: AppColors.danger, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
