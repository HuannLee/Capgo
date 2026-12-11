import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/paper_card.dart';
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

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final current = widget.current;
    return Scaffold(
      appBar: AppBar(title: const Text('Dự đoán GPA kỳ tới')),
      body: userId != widget.userId
          ? const Center(child: Text('Tài khoản đã thay đổi.'))
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                PaperCard(
                  child: Text(
                    current.gpa == null
                        ? 'Chưa đủ dữ liệu GPA tích lũy để dự đoán.'
                        : 'GPA hiện tại: ${current.gpa!.toStringAsFixed(2)} · ${current.credits} tín chỉ',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: _target,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'GPA mục tiêu (0–4)',
                  ),
                  onChanged: (value) {
                    _target = value;
                    _clearResult();
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _credits,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số tín chỉ còn lại',
                  ),
                  onChanged: (value) {
                    _credits = value;
                    _clearResult();
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _predict,
                  child: const Text('Tính GPA cần đạt'),
                ),
                if (_error != null || _required != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: PaperCard(
                      child: _error != null
                          ? Text(
                              _error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('GPA trung bình cần đạt'),
                                Text(
                                  '${_required!.toStringAsFixed(3)}/4',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineMedium,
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
