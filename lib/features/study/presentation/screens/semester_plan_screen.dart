import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/semester.dart';
import '../../domain/usecases/semester_usecases.dart';
import '../widgets/semester_courses.dart';

class SemesterPlanScreen extends ConsumerWidget {
  const SemesterPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Kế hoạch học kỳ')),
      body: userId == null
          ? const Center(child: Text('Đăng nhập để xem kế hoạch học kỳ.'))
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
    return FutureBuilder<List<Semester>>(
      future: _semesters,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Không tải được danh sách học kỳ.'),
              TextButton(onPressed: _reload, child: const Text('Thử lại')),
            ],
          );
        }
        final semesters = snapshot.requireData;
        if (semesters.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Center(child: Text('Chưa có học kỳ nào.')),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _openForm,
                icon: const Icon(Icons.add),
                label: const Text('Tạo học kỳ'),
              ),
            ],
          );
        }
        final selected = semesters.firstWhere(
          (semester) => semester.id == _selectedSemesterId,
          orElse: () => semesters.first,
        );
        return SemesterCourses(
          key: ValueKey(selected.id),
          userId: widget.userId,
          semester: selected,
          header: PaperCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Học kỳ đang chọn',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                    Flexible(
                      child:
                          MediaQuery.textScalerOf(context).scale(14) > 18 &&
                              MediaQuery.sizeOf(context).width < 400
                          ? IconButton(
                              tooltip: 'Tạo học kỳ',
                              onPressed: _openForm,
                              icon: const Icon(Icons.add),
                            )
                          : TextButton.icon(
                              onPressed: _openForm,
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Tạo học kỳ'),
                            ),
                    ),
                  ],
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    itemHeight: null,
                    dropdownColor: Theme.of(context).colorScheme.surface,
                    value: selected.id,
                    selectedItemBuilder: (context) => [
                      for (final semester in semesters)
                        Tooltip(
                          message: semester.name,
                          child: _SemesterLabel(
                            semester: semester,
                            maxLines:
                                MediaQuery.textScalerOf(context).scale(16) > 20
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
                    onChanged: (id) => setState(() => _selectedSemesterId = id),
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
    final textTheme = Theme.of(context).textTheme;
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
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(semester.academicYear, style: textTheme.bodySmall),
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

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    final canEdit = !_saving && userId == widget.userId;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Tạo học kỳ'),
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
                decoration: const InputDecoration(
                  labelText: 'Tên học kỳ',
                  hintText: 'Học kỳ 1',
                ),
                textInputAction: TextInputAction.next,
                validator: CreateSemesterUseCase.validateName,
              ),
              TextFormField(
                controller: _academicYear,
                enabled: canEdit,
                decoration: const InputDecoration(
                  labelText: 'Năm học',
                  hintText: '2026–2027',
                ),
                validator: CreateSemesterUseCase.validateAcademicYear,
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: canEdit ? _save : null,
            child: Text(_saving ? 'Đang lưu…' : 'Lưu'),
          ),
        ],
      ),
    );
  }
}
