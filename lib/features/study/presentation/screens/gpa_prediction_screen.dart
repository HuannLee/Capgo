import '../widgets/academic_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  bool _graduation = false;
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

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final current = widget.current;
    if (userId != widget.userId) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Tài khoản đã thay đổi.')),
      );
    }
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar('Dự đoán GPA'),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AcademicTabs(
                    const ['Kỳ tới', 'Tốt nghiệp'],
                    _graduation ? 1 : 0,
                    (i) => setState(() {
                      _graduation = i == 1;
                      _required = null;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  AcademicPanel(
                    children: [
                      const Text('GPA tích lũy hiện tại', style: strong),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${current.gpa?.toStringAsFixed(2) ?? '—'} / 4',
                            style: heading.copyWith(fontSize: 23),
                          ),
                          Text('${current.credits} tín chỉ tính GPA'),
                        ],
                      ),
                    ],
                  ),
                  sectionTitle(
                    _graduation ? 'Mục tiêu tốt nghiệp' : 'Mục tiêu sau kỳ tới',
                  ),
                  TextFormField(
                    initialValue: _target,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: academicField(
                      context,
                      'GPA tích lũy mong muốn',
                    ),
                    onChanged: (value) {
                      _target = value;
                      _clearResult();
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: _credits,
                    style: TextStyle(
                      fontSize: 14,
                      color: context.scheme.onSurface,
                    ),
                    keyboardType: TextInputType.number,
                    decoration: academicField(
                      context,
                      _graduation
                          ? 'Tín chỉ còn tính GPA đến tốt nghiệp'
                          : 'Tín chỉ tính GPA kỳ tới',
                    ),
                    onChanged: (value) {
                      _credits = value;
                      _clearResult();
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Text(_error!, style: TextStyle(color: context.urgent)),
                  if (_required != null)
                    AcademicPanel(
                      sage: true,
                      children: [
                        const Text('GPA trung bình cần đạt', style: strong),
                        Text(
                          _required == 0
                              ? 'Đã đạt mục tiêu theo số tín chỉ đã chọn'
                              : '${_required!.toStringAsFixed(3)}/4',
                          style: heading.copyWith(
                            fontSize: 30,
                            color: context.sage,
                          ),
                        ),
                        Text(
                          'Mục tiêu $_target trên ${current.credits + int.parse(_credits.trim())} tín chỉ tính GPA.',
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  const Text('Kết quả dự tính không thay đổi bảng điểm.'),
                ],
              ),
            ),
            StudyAction(
              'Tính GPA cần đạt',
              _predict,
              icon: Icons.calculate_outlined,
            ),
          ],
        ),
      ),
    );
  }
}
