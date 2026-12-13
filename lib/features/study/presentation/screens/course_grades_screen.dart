import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/sqlite_grade_store.dart';
import '../../domain/entities/course.dart';
import '../../domain/grades.dart';

class CourseGradesScreen extends ConsumerStatefulWidget {
  const CourseGradesScreen({
    super.key,
    required this.userId,
    required this.semesterId,
    required this.course,
  });

  final String userId;
  final String semesterId;
  final Course course;

  @override
  ConsumerState<CourseGradesScreen> createState() => _CourseGradesScreenState();
}

class _CourseGradesScreenState extends ConsumerState<CourseGradesScreen> {
  final _form = GlobalKey<FormState>();
  late final _scores = {
    for (final component in GradeComponent.values)
      component: TextEditingController(
        text: widget.course.grades?.entries[component]?.score?.toString(),
      ),
  };
  late final _weights = {
    for (final component in GradeComponent.values)
      component: TextEditingController(
        text:
            (widget.course.grades?.entries[component]?.weight ??
                    component.defaultWeight)
                .toString(),
      ),
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [..._scores.values, ..._weights.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _parse(String? text) =>
      double.tryParse((text ?? '').trim().replaceAll(',', '.'));

  String? _validate(String? text, double max, {bool optional = false}) {
    if (optional && (text ?? '').trim().isEmpty) return null;
    final value = _parse(text);
    return value != null && isInRange(value, max)
        ? null
        : 'Nhập từ 0 đến ${max.toInt()}';
  }

  Future<void> _save() async {
    if (_saving ||
        ref.read(authControllerProvider).user?.id != widget.userId ||
        !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final grades = CourseGrades({
        for (final component in GradeComponent.values)
          component: (
            score: _parse(_scores[component]!.text),
            weight: _parse(_weights[component]!.text)!,
          ),
      });
      await SqliteGradeStore(sl()).save(
        userId: widget.userId,
        semesterId: widget.semesterId,
        courseId: widget.course.id,
        grades: grades,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không lưu được điểm. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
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
    final successColor = isDark ? const Color(0xFFAEC493) : AppColors.success;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final grade = courseGradeResult(widget.course);
    final letter = grade.letter;
    final totalWeight = _weights.values.fold<double?>(0, (total, controller) {
      final weight = _parse(controller.text);
      return total == null || weight == null || !isInRange(weight, 100)
          ? null
          : total + weight;
    });
    final isExactWeight =
        totalWeight != null && (totalWeight - 100).abs() < 0.01;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Điểm thành phần',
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
          : SafeArea(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    // Course & Saved Grade Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: warmFill,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.course.name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(
                                alpha: isDark ? 0.2 : 0.14,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${widget.course.code} · ${widget.course.credits} tín chỉ',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Điểm đã lưu',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  grade.score == null
                                      ? 'Tổng kết: Chưa có điểm'
                                      : 'Tổng kết: ${grade.score!.toStringAsFixed(2)}/10',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 14,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      grade.gpa == null
                                          ? 'Hệ 4: ${grade.score == null ? 'Chưa có điểm' : 'Chờ quy đổi'}'
                                          : 'Hệ 4: ${grade.gpa!.toStringAsFixed(2)}/4',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: textPrimary,
                                      ),
                                    ),
                                    Text(
                                      letter == null || letter.isEmpty
                                          ? 'Điểm chữ: ${grade.score == null ? 'Chưa có điểm' : 'Chờ quy đổi'}'
                                          : 'Điểm chữ: $letter',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Section Header
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sửa điểm và trọng số',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Để trống ô điểm nếu chưa có điểm.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Grade Components Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0;
                              i < GradeComponent.values.length;
                              i++) ...[
                            if (i > 0)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                child: Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: dividerColor,
                                ),
                              ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  GradeComponent.values[i].label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller:
                                            _scores[GradeComponent.values[i]],
                                        enabled: !_saving,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: textPrimary,
                                        ),
                                        decoration: _fieldDecoration(
                                          labelText: 'Điểm (0–10)',
                                          fillColor: softFill,
                                          borderColor: borderColor,
                                          primary: primary,
                                          secondaryText: secondaryText,
                                        ),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        validator: (value) => _validate(
                                          value,
                                          10,
                                          optional: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: TextFormField(
                                        controller:
                                            _weights[GradeComponent.values[i]],
                                        enabled: !_saving,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: textPrimary,
                                        ),
                                        decoration: _fieldDecoration(
                                          labelText: 'Trọng số (%)',
                                          fillColor: softFill,
                                          borderColor: borderColor,
                                          primary: primary,
                                          secondaryText: secondaryText,
                                        ),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        validator: (value) =>
                                            _validate(value, 100),
                                        onChanged: (_) =>
                                            setState(() => _error = null),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Total Weight Status Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isExactWeight
                            ? AppColors.success.withValues(
                                alpha: isDark ? 0.2 : 0.12,
                              )
                            : softFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isExactWeight
                              ? AppColors.success.withValues(alpha: 0.45)
                              : borderColor,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isExactWeight
                                ? Icons.check_circle_outline_rounded
                                : Icons.info_outline_rounded,
                            size: 18,
                            color: isExactWeight ? successColor : primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              totalWeight == null
                                  ? 'Nhập trọng số từ 0 đến 100% cho mỗi thành phần.'
                                  : 'Tổng trọng số: ${totalWeight.toStringAsFixed(2)}% / 100%',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color:
                                    isExactWeight ? successColor : textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(
                            alpha: isDark ? 0.2 : 0.1,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(double.infinity, 48),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          _saving ? 'Đang lưu…' : 'Lưu điểm',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}