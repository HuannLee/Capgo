import '../widgets/academic_ui.dart';
import '../../data/sqlite_grade_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/grades.dart';

class GradeScaleScreen extends ConsumerStatefulWidget {
  const GradeScaleScreen(this.owner, {super.key});
  final String owner;
  @override
  ConsumerState<GradeScaleScreen> createState() => GradeScaleScreenState();
}

class GradeScaleScreenState extends ConsumerState<GradeScaleScreen> {
  final store = SqliteGradeStore(sl());
  late var load = store.scale(widget.owner);
  String? error;
  bool busy = false;
  List<double>? limits, points;
  int revision = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.page,
    appBar: context.studyBar('Thang điểm cá nhân'),
    body: FutureBuilder(
      future: load,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() => load = store.scale(widget.owner)),
              child: const Text('Không tải được cấu hình. Thử lại'),
            ),
          );
        }
        if (!snap.hasData) return const LinearProgressIndicator();
        limits ??= [...snap.requireData.thresholds];
        points ??= [...snap.requireData.points];
        return SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const AcademicPanel(
                      children: [
                        Text('Bảng quy đổi tham khảo', style: heading),
                        Text(
                          'Mỗi ngưỡng áp dụng đến dưới ngưỡng hàng trên. Đây là cấu hình cá nhân, chưa xác minh theo quy chế VKU. F không đạt.',
                        ),
                      ],
                    ),
                    sectionTitle('Quy đổi hệ 10 sang hệ 4'),
                    PaperCard(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        key: ValueKey(revision),
                        spacing: 6,
                        children: [
                          Row(
                            children: [
                              for (final label in [
                                'Từ điểm',
                                'Điểm chữ',
                                'Hệ 4',
                              ])
                                Expanded(
                                  child: Text(
                                    label,
                                    textAlign: TextAlign.center,
                                    style: strong,
                                  ),
                                ),
                            ],
                          ),
                          for (final (i, label) in GradeScale.letters.indexed)
                            Row(
                              children: [
                                for (final values in [limits!, points!]) ...[
                                  if (values == points)
                                    Expanded(
                                      child: Text(
                                        label,
                                        textAlign: TextAlign.center,
                                        style: strong,
                                      ),
                                    ),
                                  Expanded(
                                    child: TextFormField(
                                      initialValue: values[i].toString(),
                                      enabled: !busy && i < 7,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      textAlign: TextAlign.center,
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        contentPadding: EdgeInsets.all(10),
                                      ),
                                      onChanged: (s) => values[i] =
                                          double.tryParse(
                                            s.replaceAll(',', '.'),
                                          ) ??
                                          double.nan,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.restore),
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              limits = [...const GradeScale().thresholds];
                              points = [...const GradeScale().points];
                              revision++;
                              error = null;
                            }),
                      label: const Text('Khôi phục thang điểm mẫu'),
                    ),
                  ],
                ),
              ),
              if (error != null)
                Text(error!, style: TextStyle(color: context.urgent)),
              StudyAction(
                busy ? 'Đang lưu…' : 'Lưu thang điểm',
                busy
                    ? null
                    : () async {
                        if (ref.read(authControllerProvider).user?.id !=
                            widget.owner) {
                          return;
                        }
                        setState(() => busy = true);
                        try {
                          final rules = GradeScale(
                            thresholds: limits!,
                            points: points!,
                          )..validate();
                          await store.saveTarget(
                            widget.owner,
                            await store.loadTarget(widget.owner),
                            rules: rules,
                          );
                          if (context.mounted) Navigator.pop(context, rules);
                        } catch (e) {
                          if (mounted) {
                            setState(() {
                              busy = false;
                              error = e is FormatException
                                  ? e.message
                                  : 'Không lưu được cấu hình.';
                            });
                          }
                        }
                      },
              ),
            ],
          ),
        );
      },
    ),
  );
}
