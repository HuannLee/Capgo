import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/semester.dart';
import '../../domain/usecases/semester_usecases.dart';
import '../widgets/semester_courses.dart';

class SemesterPlanScreen extends ConsumerWidget {
  const SemesterPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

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
          'Kế hoạch học kỳ',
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
                'Đăng nhập để xem kế hoạch học kỳ.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            )
          : _SemesterList(key: ValueKey(userId), userId: userId),
    );
  }
}

class _SemesterList extends StatefulWidget {
  const _SemesterList({super.key, required this.userId});

  final String userId;

  @override
  State<_SemesterList> createState() => _SemesterListState();
}

class _SemesterListState extends State<_SemesterList> {
  late Future<List<Semester>> _semesters = _load();
  String? _selectedSemesterId;

  Future<List<Semester>> _load() => sl<GetSemestersUseCase>()(widget.userId);

  void _reload() {
    final semesters = _load();
    setState(() {
      _semesters = semesters;
    });
  }

  Future<void> _openForm() async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateSemesterDialog(userId: widget.userId),
    );
    if (mounted && created == true) _reload();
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

    return FutureBuilder<List<Semester>>(
      future: _semesters,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done &&
            !snapshot.hasData) {
          return Center(child: CircularProgressIndicator(color: primary));
        }
        if (snapshot.hasError) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Text(
                      'Không tải được danh sách học kỳ.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: secondaryText),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _reload,
                      style: TextButton.styleFrom(foregroundColor: primary),
                      child: const Text(
                        'Thử lại',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        final semesters = snapshot.requireData;
        if (semesters.isEmpty) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: softFill,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.calendar_month_outlined,
                        size: 26,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Chưa có học kỳ nào.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _openForm,
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: primaryOnFill,
                          minimumSize: const Size(double.infinity, 46),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: const Text(
                          'Tạo học kỳ',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        final selected = semesters.firstWhere(
          (semester) => semester.id == _selectedSemesterId,
          orElse: () => semesters.first,
        );
        final compactAction =
            MediaQuery.textScalerOf(context).scale(14) > 18 &&
            MediaQuery.sizeOf(context).width < 400;

        return SemesterCourses(
          key: ValueKey(selected.id),
          userId: widget.userId,
          semester: selected,
          header: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Học kỳ đang chọn',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: secondaryText,
                        ),
                      ),
                    ),
                    Flexible(
                      child: compactAction
                          ? IconButton(
                              tooltip: 'Tạo học kỳ',
                              onPressed: _openForm,
                              icon: Icon(Icons.add_rounded, color: primary),
                            )
                          : TextButton.icon(
                              onPressed: _openForm,
                              style: TextButton.styleFrom(
                                foregroundColor: primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 17),
                              label: const Text(
                                'Tạo học kỳ',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 0.9),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      itemHeight: null,
                      dropdownColor: surface,
                      iconEnabledColor: primary,
                      value: selected.id,
                      selectedItemBuilder: (context) => [
                        for (final semester in semesters)
                          Tooltip(
                            message: semester.name,
                            child: _SemesterLabel(
                              semester: semester,
                              maxLines:
                                  MediaQuery.textScalerOf(context).scale(16) >
                                      20
                                  ? 1
                                  : 2,
                            ),
                          ),
                      ],
                      items: [
                        for (final semester in semesters)
                          DropdownMenuItem(
                            value: semester.id,
                            child: _SemesterLabel(semester: semester),
                          ),
                      ],
                      onChanged: (id) =>
                          setState(() => _selectedSemesterId = id),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SemesterLabel extends StatelessWidget {
  const _SemesterLabel({required this.semester, this.maxLines});

  final Semester semester;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            semester.name,
            maxLines: maxLines,
            overflow: maxLines == null
                ? TextOverflow.clip
                : TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            semester.academicYear,
            style: TextStyle(fontSize: 12, color: secondaryText),
          ),
        ],
      ),
    );
  }
}

class _CreateSemesterDialog extends ConsumerStatefulWidget {
  const _CreateSemesterDialog({required this.userId});

  final String userId;

  @override
  ConsumerState<_CreateSemesterDialog> createState() =>
      _CreateSemesterDialogState();
}

class _CreateSemesterDialogState extends ConsumerState<_CreateSemesterDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _academicYear = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _academicYear.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await sl<CreateSemesterUseCase>()(
        userId: widget.userId,
        name: _name.text,
        academicYear: _academicYear.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Không lưu được học kỳ. Vui lòng thử lại.';
      });
    }
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required String hintText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      hintStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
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
    final canEdit = !_saving && userId == widget.userId;

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
        title: Text(
          'Tạo học kỳ',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        scrollable: true,
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              TextFormField(
                controller: _name,
                enabled: canEdit,
                style: TextStyle(fontSize: 14, color: textPrimary),
                decoration: _fieldDecoration(
                  labelText: 'Tên học kỳ',
                  hintText: 'Học kỳ 1',
                  fillColor: softFill,
                  borderColor: borderColor,
                  primary: primary,
                  secondaryText: secondaryText,
                ),
                textInputAction: TextInputAction.next,
                validator: CreateSemesterUseCase.validateName,
              ),
              TextFormField(
                controller: _academicYear,
                enabled: canEdit,
                style: TextStyle(fontSize: 14, color: textPrimary),
                decoration: _fieldDecoration(
                  labelText: 'Năm học',
                  hintText: '2026–2027',
                  fillColor: softFill,
                  borderColor: borderColor,
                  primary: primary,
                  secondaryText: secondaryText,
                ),
                validator: CreateSemesterUseCase.validateAcademicYear,
              ),
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(
                      alpha: isDark ? 0.2 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                ),
            ],
          ),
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
            child: Text(
              _saving ? 'Đang lưu…' : 'Lưu',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}