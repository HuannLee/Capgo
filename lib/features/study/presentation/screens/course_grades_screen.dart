import '../widgets/academic_ui.dart';
import 'grade_scale_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  late bool _included = widget.course.grades?.included ?? true;
  String _goal = '';
  CourseGrades? get _draft {
    try {
      return CourseGrades({
        for (final c in GradeComponent.values)
          c: (
            score: _scores[c]!.text.trim().isEmpty
                ? null
                : (_parse(_scores[c]!.text) ?? double.nan),
            weight: _parse(_weights[c]!.text) ?? double.nan,
          ),
      }, included: _included);
    } on FormatException {
      return null;
    }
  }

  String _forecast() {
    final grades = _draft;
    if (grades == null) return 'Kiểm tra điểm và trọng số.';
    try {
      final needed = grades.requiredFinal(_parse(_goal) ?? double.nan);
      return needed == 0
          ? 'Đã đạt mục tiêu theo trọng số.'
          : 'Cuối kỳ cần ít nhất ${((needed * 100 - 1e-9).ceil() / 100).toStringAsFixed(2)}/10';
    } on FormatException catch (e) {
      return e.message;
    }
  }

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
      }, included: _included);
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

  bool forecast = false;
  String? result;
  late GradeScale scale = widget.course.scale;
  Widget input(GradeComponent c, bool score) => Expanded(
    child: TextFormField(
      controller: score ? _scores[c] : _weights[c],
      enabled: !_saving,
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        isDense: true,
        errorMaxLines: 4,
        hintText: score ? '—' : '%',
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      ),
      validator: (v) => _validate(v, score ? 10 : 100, optional: score),
      onChanged: (_) => setState(() {
        result = null;
        _error = null;
      }),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final self = scale.convert(_draft?.finalScore);
    final recorded = hasRecordedGrade(widget.course);
    final grade = recorded ? courseGradeResult(widget.course) : self;
    final letter = grade.letter;
    final totalWeight = _weights.values.fold<double?>(0, (total, controller) {
      final weight = _parse(controller.text);
      return total == null || weight == null || !isInRange(weight, 100)
          ? null
          : total + weight;
    });
    final isExactWeight =
        totalWeight != null && (totalWeight - 100).abs() < 0.01;
    if (userId != widget.userId) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Tài khoản đã thay đổi.')),
      );
    }
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar('Điểm môn học'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    AcademicPanel(
                      children: [
                        Text(
                          widget.course.name,
                          style: heading.copyWith(fontSize: 19),
                        ),
                        Text(
                          '${widget.course.code} · ${widget.course.credits} tín chỉ',
                        ),
                        if (!forecast)
                          Wrap(
                            spacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                grade.score == null
                                    ? 'Chưa có điểm'
                                    : '${grade.score!.toStringAsFixed(2)}/10',
                                style: heading.copyWith(fontSize: 24),
                              ),
                              if (letter != null) Text('Điểm chữ: $letter'),
                              if (grade.gpa != null)
                                Text(
                                  'Hệ 4: ${grade.gpa!.toStringAsFixed(2)}/4',
                                ),
                            ],
                          ),
                        if (recorded)
                          const Text('Điểm đã ghi nhận được ưu tiên tính GPA.'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AcademicTabs(
                      const ['Điểm thực tế', 'Dự tính cuối kỳ'],
                      forecast ? 1 : 0,
                      (i) => setState(() {
                        forecast = i == 1;
                        _error = null;
                      }),
                    ),
                    if (!forecast) ...[
                      sectionTitle('Điểm thành phần'),
                      PaperCard(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          spacing: 8,
                          children: [
                            const Row(
                              spacing: 6,
                              children: [
                                Expanded(flex: 3, child: Text('Thành phần')),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Điểm / 10',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Trọng số (%)',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                            for (final c in GradeComponent.values)
                              Row(
                                spacing: 6,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Text(c.label, style: strong),
                                  ),
                                  Expanded(
                                    flex: 4,
                                    child: Row(
                                      spacing: 6,
                                      children: [
                                        input(c, true),
                                        input(c, false),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            Text(
                              totalWeight == null
                                  ? 'Nhập trọng số từ 0 đến 100% cho mỗi thành phần.'
                                  : 'Tổng trọng số: ${totalWeight.toStringAsFixed(2)}% / 100%',
                              style: strong.copyWith(
                                color: isExactWeight
                                    ? context.sage
                                    : context.urgent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('Để trống ô điểm nếu chưa có điểm.'),
                      if (recorded)
                        Text(
                          self.score == null
                              ? 'Tự nhập chưa đủ điểm'
                              : 'Tự nhập · ${self.score!.toStringAsFixed(2)}/10 · ${self.letter} · ${self.gpa}/4',
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tính môn này vào GPA'),
                        value: _included,
                        onChanged: _saving
                            ? null
                            : (v) => setState(() => _included = v),
                      ),
                      PaperCard(
                        onTap: () async {
                          final updated = await Navigator.of(context)
                              .push<GradeScale>(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      GradeScaleScreen(widget.userId),
                                ),
                              );
                          if (mounted && updated != null) {
                            setState(() => scale = updated);
                          }
                        },
                        child: const Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Thang điểm cá nhân', style: strong),
                                  Text('Xem hoặc điều chỉnh quy đổi'),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ] else ...[
                      sectionTitle('Điểm đã có'),
                      PaperCard(
                        child: Column(
                          spacing: 12,
                          children: [
                            for (final c in GradeComponent.values.where(
                              (c) => c != GradeComponent.finalExam,
                            ))
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${c.label} · ${_weights[c]!.text}%    ',
                                  ),
                                  Text(
                                    _scores[c]!.text.isEmpty
                                        ? '—'
                                        : _scores[c]!.text,
                                    style: strong,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const ValueKey('final-target'),
                        initialValue: _goal,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: academicField(
                          context,
                          'Tổng kết mong muốn (0–10)',
                        ),
                        onChanged: (v) => setState(() {
                          _goal = v;
                          result = null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      AcademicPanel(
                        sage: true,
                        children: [
                          const Text('Điểm cuối kỳ cần đạt', style: strong),
                          if (result != null) Text(result!, style: heading),
                          Text(
                            'Trọng số ${_weights[GradeComponent.finalExam]!.text}%',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Dự tính theo trọng số, không áp dụng điểm liệt và không lưu vào điểm thật.',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_error != null)
              Text(_error!, style: TextStyle(color: context.urgent)),
            StudyAction(
              forecast
                  ? 'Tính điểm cần đạt'
                  : _saving
                  ? 'Đang lưu…'
                  : 'Lưu điểm',
              _saving
                  ? null
                  : forecast
                  ? () {
                      FocusScope.of(context).unfocus();
                      setState(() => result = _forecast());
                    }
                  : _save,
            ),
          ],
        ),
      ),
    );
  }
}
