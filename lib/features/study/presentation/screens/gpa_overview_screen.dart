import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/sqlite_grade_store.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/semester.dart';
import '../../domain/grades.dart';
import '../../domain/usecases/course_usecases.dart';
import '../../domain/usecases/semester_usecases.dart';
import '../widgets/gpa_history_chart.dart';
import 'gpa_prediction_screen.dart';

typedef _SemesterGpa = ({Semester semester, List<Course> courses});

final _gpaOverview = FutureProvider.autoDispose
    .family<(double, List<_SemesterGpa>), String>((_, userId) async {
      final semesters = await sl<GetSemestersUseCase>()(userId);
      final ordered = semesters.indexed.toList()
        ..sort((a, b) {
          final year = a.$2.academicYear.compareTo(b.$2.academicYear);
          return year == 0 ? b.$1.compareTo(a.$1) : year;
        });
      final history = await Future.wait([
        for (final (_, semester) in ordered)
          sl<GetCoursesUseCase>()(
            userId: userId,
            semesterId: semester.id,
          ).then((courses) => (semester: semester, courses: courses)),
      ]);
      return (await SqliteGradeStore(sl()).loadTarget(userId), history);
    });

class GpaOverviewScreen extends ConsumerWidget {
  const GpaOverviewScreen({super.key});

  Future<void> _editTarget(
    BuildContext context,
    WidgetRef ref,
    String userId,
    double target,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditGpaTarget(userId: userId, target: target),
    );
    if (context.mounted && saved == true) ref.invalidate(_gpaOverview(userId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Tổng quan GPA',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: userId == null
          ? Center(
              child: Text(
                'Đăng nhập để xem GPA.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            )
          : ref
                .watch(_gpaOverview(userId))
                .when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: primary),
                  ),
                  error: (_, _) => Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(_gpaOverview(userId)),
                      style: TextButton.styleFrom(foregroundColor: primary),
                      child: const Text(
                        'Không tải được GPA. Thử lại',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  data: (data) {
                    final (target, history) = data;
                    final summary = summarizeGrades(
                      history.expand((item) => item.courses),
                    );
                    final points = [
                      for (final item in history)
                        summarizeGrades(item.courses).gpa,
                    ];
                    final pending = history.expand((item) => item.courses).any((
                      course,
                    ) {
                      final grade = courseGradeResult(course);
                      return grade.score != null && grade.gpa == null;
                    });

                    return ListView(
                      key: ValueKey(userId),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        // Hero Cumulative GPA Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: warmFill,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'GPA tích lũy',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: secondaryText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                summary.gpa?.toStringAsFixed(2) ??
                                    'Chưa có GPA',
                                style: TextStyle(
                                  fontSize: summary.gpa != null ? 34 : 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Text(
                                  '${summary.credits} tín chỉ dùng để tính GPA',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                              ),
                              if (pending) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 15,
                                      color: secondaryText,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Một số môn đang chờ quy đổi sang thang 4.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: secondaryText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Target GPA Card
                        Material(
                          color: surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: borderColor),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: softFill,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.flag_outlined,
                                size: 20,
                                color: primary,
                              ),
                            ),
                            title: Text(
                              'Mục tiêu GPA: ${target.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Chỉnh mục tiêu GPA',
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: primary,
                              ),
                              onPressed: () =>
                                  _editTarget(context, ref, userId, target),
                            ),
                            onTap: () =>
                                _editTarget(context, ref, userId, target),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Prediction Button
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => GpaPredictionScreen(
                                  userId: userId,
                                  current: summary,
                                  target: target,
                                ),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primary,
                              backgroundColor: surface,
                              side: BorderSide(
                                color: primary.withValues(alpha: 0.5),
                              ),
                              minimumSize: const Size(double.infinity, 46),
                              shape: const StadiumBorder(),
                            ),
                            icon: const Icon(
                              Icons.auto_graph_rounded,
                              size: 19,
                            ),
                            label: const Text(
                              'Dự đoán GPA kỳ tới',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        // History Section Header
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            'Lịch sử GPA theo học kỳ',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                        ),

                        // Chart Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor),
                          ),
                          child: summary.gpa != null
                              ? GpaHistoryChart(points: points, target: target)
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Text(
                                    'Chưa có điểm hệ 4 để vẽ biểu đồ.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: secondaryText,
                                    ),
                                  ),
                                ),
                        ),

                        if (history.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Material(
                            color: surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: borderColor),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (var i = 0; i < history.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      indent: 14,
                                      endIndent: 14,
                                      color: dividerColor,
                                    ),
                                  ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 4,
                                    ),
                                    title: Text(
                                      history[i].semester.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      history[i].semester.academicYear,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: secondaryText,
                                      ),
                                    ),
                                    trailing: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: points[i] != null
                                            ? primary.withValues(
                                                alpha: isDark ? 0.18 : 0.12,
                                              )
                                            : softFill,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        points[i]?.toStringAsFixed(2) ??
                                            'Chưa có GPA',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: points[i] != null
                                              ? primary
                                              : secondaryText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
    );
  }
}

class _EditGpaTarget extends ConsumerStatefulWidget {
  const _EditGpaTarget({required this.userId, required this.target});

  final String userId;
  final double target;

  @override
  ConsumerState<_EditGpaTarget> createState() => _EditGpaTargetState();
}

class _EditGpaTargetState extends ConsumerState<_EditGpaTarget> {
  late String _input = widget.target.toString();
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving || ref.read(authControllerProvider).user?.id != widget.userId) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final target =
          double.tryParse(_input.trim().replaceAll(',', '.')) ?? double.nan;
      await SqliteGradeStore(sl()).saveTarget(widget.userId, target);
      if (mounted) Navigator.of(context).pop(true);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không lưu được mục tiêu. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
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
    if (userId != widget.userId) {
      return AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        content: Text(
          'Tài khoản đã thay đổi.',
          style: TextStyle(color: textPrimary),
        ),
      );
    }
    final canEdit = !_saving;

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      title: Text(
        'Chỉnh mục tiêu GPA',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      scrollable: true,
      content: TextFormField(
        enabled: canEdit,
        initialValue: _input,
        style: TextStyle(fontSize: 14, color: textPrimary),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'GPA mục tiêu',
          labelStyle: TextStyle(fontSize: 13, color: secondaryText),
          errorText: _error,
          filled: true,
          fillColor: softFill,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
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
        ),
        onChanged: (value) => _input = value,
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: secondaryText),
          child: const Text(
            'Hủy',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        FilledButton(
          onPressed: canEdit ? _save : null,
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: primaryOnFill,
            shape: const StadiumBorder(),
          ),
          child: const Text(
            'Lưu mục tiêu',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}