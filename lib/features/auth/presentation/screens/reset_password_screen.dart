import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../controllers/auth_controller.dart';

/// Màn hình 01.04 & 01.05 tinh giản - Khôi phục & Đặt lại mật khẩu cơ bản.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await ref.read(authControllerProvider.notifier).resetPassword(
          identifier: _identifierController.text,
          newPassword: _passwordController.text,
          confirmPassword: _confirmController.text,
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã cập nhật mật khẩu mới thành công!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    } else {
      final err = ref.read(authControllerProvider).errorMessage ??
          'Không thể đặt lại mật khẩu.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pass = _passwordController.text;
    final hasLen = pass.length >= 8;
    final hasCase =
        pass.contains(RegExp(r'[A-Z]')) && pass.contains(RegExp(r'[a-z]'));
    final hasNumOrSpec = pass.contains(RegExp(r'[0-9!@#$%^&*]'));
    final matches =
        pass.isNotEmpty && pass == _confirmController.text;

    return Scaffold(
      appBar: AppBar(title: const Text('Đặt lại mật khẩu')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tìm lại không gian của bạn',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Nhập email hoặc mã sinh viên đã liên kết và mật khẩu mới.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              const Text(
                'Email hoặc mã sinh viên',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _identifierController,
                decoration:
                    const InputDecoration(hintText: 'SV240001 hoặc email'),
              ),
              const SizedBox(height: 14),
              const Text(
                'Mật khẩu mới',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _passwordController,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: '••••••••••••'),
              ),
              const SizedBox(height: 14),
              const Text(
                'Nhập lại mật khẩu mới',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _confirmController,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: '••••••••••••'),
              ),
              const SizedBox(height: 16),
              _RuleRow(label: 'Ít nhất 8 ký tự', met: hasLen),
              _RuleRow(label: 'Có chữ hoa và chữ thường', met: hasCase),
              _RuleRow(label: 'Có số hoặc ký tự đặc biệt', met: hasNumOrSpec),
              _RuleRow(label: 'Hai mật khẩu trùng khớp', met: matches),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submit,
                child: const Text('Lưu mật khẩu & quay lại'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final String label;
  final bool met;
  const _RuleRow({required this.label, required this.met});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: met ? AppColors.success : AppColors.textHint,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: met ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
