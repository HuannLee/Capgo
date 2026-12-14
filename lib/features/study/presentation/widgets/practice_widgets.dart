import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/practice_providers.dart';

Future<bool> confirmStudy(
  BuildContext context,
  String title, {
  String action = 'Xóa',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    ) ==
    true;

Future<String?> studyInput(
  BuildContext context,
  String label,
  String initial, {
  bool numeric = false,
}) async {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(label),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        keyboardType: numeric ? TextInputType.number : TextInputType.text,
        onChanged: (s) => value = s,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Hủy')),
        FilledButton(
          onPressed: () => Navigator.pop(c, value.trim()),
          child: const Text('Lưu'),
        ),
      ],
    ),
  );
}

class CoursePicker extends ConsumerWidget {
  const CoursePicker(
    this.user,
    this.value,
    this.change, {
    super.key,
    this.filter = false,
    this.enabled = true,
  });
  final String user;
  final String? value;
  final ValueChanged<String?> change;
  final bool filter, enabled;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = courseChoicesProvider(user);
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Tải lại môn học'),
          ),
          data: (courses) => DropdownButton<String>(
            isExpanded: true,
            value: value ?? '',
            items: [
              if (filter)
                const DropdownMenuItem(
                  value: '',
                  child: Text('Tất cả môn học'),
                ),
              DropdownMenuItem(
                value: filter ? 'none' : '',
                child: const Text('Không gắn môn'),
              ),
              if (value != null &&
                  value != 'none' &&
                  !courses.containsKey(value))
                DropdownMenuItem(
                  value: value,
                  child: const Text('Môn không còn trong danh sách'),
                ),
              for (final c in courses.entries)
                DropdownMenuItem(
                  value: c.key,
                  child: Text(c.value, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: enabled ? (s) => change(s == '' ? null : s) : null,
          ),
        );
  }
}
