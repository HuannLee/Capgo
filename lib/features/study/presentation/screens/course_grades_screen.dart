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

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final grade = courseGradeResult(widget.course);
    final theme = Theme.of(context);
    final letter = grade.letter;
    final totalWeight = _weights.values.fold<double?>(0, (total, controller) {
      final weight = _parse(controller.text);
      return total == null || weight == null || !isInRange(weight, 100)
          ? null
          : total + weight;
    });
    return Scaffold(
      appBar: AppBar(title: const Text('Điểm thành phần')),
      body: userId != widget.userId
          ? const Center(child: Text('Tài khoản đã thay đổi.'))
          : SafeArea(
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(widget.course.name, style: theme.textTheme.titleLarge),
                    Text(
                      '${widget.course.code} · ${widget.course.credits} tín chỉ',
                    ),
                    const SizedBox(height: 12),
                    Text('Điểm đã lưu', style: theme.textTheme.titleMedium),
                    Text(
                      grade.score == null
                          ? 'Tổng kết: Chưa có điểm'
                          : 'Tổng kết: ${grade.score!.toStringAsFixed(2)}/10',
                    ),
                    Text(
                      grade.gpa == null
                          ? 'Hệ 4: ${grade.score == null ? 'Chưa có điểm' : 'Chờ quy đổi'}'
                          : 'Hệ 4: ${grade.gpa!.toStringAsFixed(2)}/4',
                    ),
                    Text(
                      letter == null || letter.isEmpty
                          ? 'Điểm chữ: ${grade.score == null ? 'Chưa có điểm' : 'Chờ quy đổi'}'
                          : 'Điểm chữ: $letter',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Sửa điểm và trọng số',
                      style: theme.textTheme.titleMedium,
                    ),
                    const Text('Để trống ô điểm nếu chưa có điểm.'),
                    for (final component in GradeComponent.values) ...[
                      const SizedBox(height: 16),
                      Text(
                        component.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _scores[component],
                              enabled: !_saving,
                              decoration: const InputDecoration(
                                labelText: 'Điểm (0–10)',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: (value) =>
                                  _validate(value, 10, optional: true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _weights[component],
                              enabled: !_saving,
                              decoration: const InputDecoration(
                                labelText: 'Trọng số (%)',
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: (value) => _validate(value, 100),
                              onChanged: (_) => setState(() => _error = null),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      totalWeight == null
                          ? 'Nhập trọng số từ 0 đến 100% cho mỗi thành phần.'
                          : 'Tổng trọng số: ${totalWeight.toStringAsFixed(2)}% / 100%',
                      style: theme.textTheme.titleSmall,
                    ),
                    if (_error != null)
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Đang lưu…' : 'Lưu điểm'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
