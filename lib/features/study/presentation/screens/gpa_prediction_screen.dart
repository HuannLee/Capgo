import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/grades.dart';

class GpaPredictionScreen extends ConsumerStatefulWidget {
  const GpaPredictionScreen({
    super.key,
    required this.userId,
    required this.current,
    required this.target,
  });

  final String userId;
  final GpaSummary current;
  final double target;

  @override
  ConsumerState<GpaPredictionScreen> createState() =>
      _GpaPredictionScreenState();
}

class _GpaPredictionScreenState extends ConsumerState<GpaPredictionScreen> {
  late String _target = widget.target.toString();
  String _credits = '';
  String? _error;
  double? _required;

  void _predict() {
    FocusScope.of(context).unfocus();
    final target = double.tryParse(_target.trim().replaceAll(',', '.'));
    final credits = int.tryParse(_credits.trim(), radix: 10);
    try {
      final requiredGpa = predictRequiredGpa(
        widget.current,
        target ?? double.nan,
        credits ?? 0,
      );
      setState(() {
        _required = requiredGpa;
        _error = null;
      });
    } on FormatException catch (error) {
      setState(() {
        _required = null;
        _error = error.message;
      });
    }
  }

  void _clearResult() {
    if (_required == null && _error == null) return;
    setState(() {
      _required = null;
      _error = null;
    });
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final current = widget.current;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Dự đoán GPA kỳ tới',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: userId != widget.userId
          ? Center(
              child: Text(
                'Tài khoản đã thay đổi.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                // Current GPA Summary Card
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: warmFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderColor),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.school_outlined,
                          size: 20,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          current.gpa == null
                              ? 'Chưa đủ dữ liệu GPA tích lũy để dự đoán.'
                              : 'GPA hiện tại: ${current.gpa!.toStringAsFixed(2)} · ${current.credits} tín chỉ',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                            color: textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Input Form Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        initialValue: _target,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: _fieldDecoration(
                          labelText: 'GPA mục tiêu (0–4)',
                          fillColor: softFill,
                          borderColor: borderColor,
                          primary: primary,
                          secondaryText: secondaryText,
                        ),
                        onChanged: (value) {
                          _target = value;
                          _clearResult();
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: _credits,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        keyboardType: TextInputType.number,
                        decoration: _fieldDecoration(
                          labelText: 'Số tín chỉ còn lại',
                          fillColor: softFill,
                          borderColor: borderColor,
                          primary: primary,
                          secondaryText: secondaryText,
                        ),
                        onChanged: (value) {
                          _credits = value;
                          _clearResult();
                        },
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _predict,
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(double.infinity, 48),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.calculate_outlined, size: 19),
                        label: const Text(
                          'Tính GPA cần đạt',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_error != null || _required != null) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: _error != null
                        ? Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withValues(
                                alpha: isDark ? 0.18 : 0.1,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.danger.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  size: 19,
                                  color: AppColors.danger,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.5),
                                width: 1.2,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'GPA trung bình cần đạt',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${_required!.toStringAsFixed(3)}/4',
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ],
            ),
    );
  }
}