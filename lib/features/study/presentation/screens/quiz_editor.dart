import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/flashcards.dart';
import '../../domain/quiz.dart';
import '../providers/practice_providers.dart';
import '../widgets/practice_widgets.dart';

Future<void> editQuiz(
  BuildContext context,
  String user, {
  QuizSet? set,
  FlashcardDeck? deck,
}) async {
  try {
    final questions = deck == null ? null : generateQuestions(deck);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _QuizEditor(user, set, deck, questions),
      ),
    );
  } on FormatException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _QuizEditor extends ConsumerStatefulWidget {
  const _QuizEditor(this.user, this.set, this.deck, this.questions);
  final String user;
  final QuizSet? set;
  final FlashcardDeck? deck;
  final List<QuizQuestion>? questions;
  @override
  ConsumerState<_QuizEditor> createState() => _QuizEditorState();
}

class _QuizEditorState extends ConsumerState<_QuizEditor> {
  late String name = widget.set?.title ?? widget.deck?.title ?? '';
  late String? course = widget.set?.courseId ?? widget.deck?.courseId;
  late final items = <QuizQuestion>[
    ...?widget.questions ?? widget.set?.questions,
  ];
  bool busy = false;
  String? error;
  Future<void> edit([QuizQuestion? q]) async {
    final result = await showDialog<QuizQuestion>(
      context: context,
      builder: (_) => _QuestionForm(q),
    );
    if (result != null && mounted) {
      setState(() {
        if (q == null) {
          items.add(result);
        } else {
          items[items.indexOf(q)] = result;
        }
      });
    }
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final subject = ref
          .read(courseChoicesProvider(widget.user))
          .valueOrNull?[course];
      final set = QuizSet(
        widget.set?.id ?? const Uuid().v4(),
        name.trim(),
        [
          for (final q in items)
            QuizQuestion(
              id: q.id,
              course: subject ?? name.trim(),
              prompt: q.prompt,
              options: q.options,
              correctIndex: q.correctIndex,
              explanation: q.explanation,
            ),
        ],
        courseId: course,
        course: subject,
      );
      await ref.read(practiceStoreProvider).save(widget.user, set);
      if (!mounted) return;
      ref.invalidate(personalQuizzesProvider(widget.user));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e is FormatException ? e.message : 'Không lưu được Quiz.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Soạn Quiz')),
    body: AbsorbPointer(
      absorbing: busy,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            initialValue: name,
            decoration: const InputDecoration(labelText: 'Tên bộ Quiz'),
            onChanged: (v) => name = v,
          ),
          CoursePicker(widget.user, course, (v) => setState(() => course = v)),
          if (widget.deck != null)
            const Text(
              'Hãy kiểm tra ý nghĩa từng đáp án nhiễu trước khi lưu. Các câu trống, trùng hoặc mơ hồ đã được lọc.',
            ),
          for (final (i, q) in items.indexed)
            Card(
              child: ListTile(
                title: Text('${i + 1}. ${q.prompt}'),
                subtitle: Text(
                  [
                    for (final (j, a) in q.options.indexed)
                      '${j == q.correctIndex ? "✓" : "•"} $a',
                  ].join('\n'),
                ),
                onTap: () => edit(q),
                trailing: IconButton(
                  tooltip: 'Xóa câu hỏi',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (await confirmStudy(context, 'Xóa câu hỏi?') &&
                        mounted) {
                      setState(() => items.remove(q));
                    }
                  },
                ),
              ),
            ),
          OutlinedButton(
            onPressed: () => edit(),
            child: const Text('Thêm câu hỏi'),
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          FilledButton(
            onPressed: save,
            child: Text(busy ? 'Đang lưu…' : 'Lưu Quiz'),
          ),
        ],
      ),
    ),
  );
}

class _QuestionForm extends StatefulWidget {
  const _QuestionForm(this.q);
  final QuizQuestion? q;
  @override
  State<_QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends State<_QuestionForm> {
  late String prompt = widget.q?.prompt ?? '',
      reason = widget.q?.explanation ?? '';
  late final answers = widget.q?.options.toList() ?? List.filled(4, '');
  late int index = widget.q?.correctIndex ?? -1;
  String? error;
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Câu hỏi'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          initialValue: prompt,
          maxLines: null,
          decoration: const InputDecoration(labelText: 'Nội dung câu hỏi'),
          onChanged: (v) => prompt = v,
        ),
        for (var i = 0; i < 4; i++)
          TextFormField(
            initialValue: answers[i],
            maxLines: null,
            onChanged: (v) => answers[i] = v,
            decoration: InputDecoration(
              labelText: 'Phương án ${i + 1}',
              suffixIcon: IconButton(
                tooltip: 'Chọn đáp án đúng',
                icon: Icon(
                  index == i ? Icons.check_circle : Icons.circle_outlined,
                ),
                onPressed: () => setState(() => index = i),
              ),
            ),
          ),
        TextFormField(
          initialValue: reason,
          maxLines: null,
          decoration: const InputDecoration(labelText: 'Giải thích (tùy chọn)'),
          onChanged: (v) => reason = v,
        ),
        if (error != null) Text(error!),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () {
          final q = QuizQuestion(
            id: widget.q?.id ?? const Uuid().v4(),
            course: '',
            prompt: prompt.trim(),
            options: answers.map((a) => a.trim()).toList(),
            correctIndex: index,
            explanation: reason.trim().isEmpty ? null : reason.trim(),
          );
          try {
            QuizSet('', 'Quiz', [q]).validate();
            Navigator.pop(context, q);
          } on FormatException catch (e) {
            setState(() => error = e.message);
          }
        },
        child: const Text('Xong'),
      ),
    ],
  );
}

Future<(QuizSet, Duration)?> configureQuiz(BuildContext context, QuizSet set) {
  var count = set.questions.length, seconds = count * 30;
  bool shuffle = false, options = false;
  String? error;
  return showDialog<(QuizSet, Duration)>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        scrollable: true,
        title: Text(set.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: '$count',
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Số câu (1–${set.questions.length})',
              ),
              onChanged: (v) => count = int.tryParse(v) ?? 0,
            ),
            TextFormField(
              initialValue: '$seconds',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Thời gian (giây)'),
              onChanged: (v) => seconds = int.tryParse(v) ?? 0,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Đảo câu hỏi'),
              value: shuffle,
              onChanged: (v) => update(() => shuffle = v!),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Đảo đáp án'),
              value: options,
              onChanged: (v) => update(() => options = v!),
            ),
            if (error != null) Text(error!),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              if (seconds < 1 ||
                  seconds > 86400 ||
                  count < 1 ||
                  count > set.questions.length) {
                update(
                  () => error = 'Kiểm tra số câu và thời gian (1–86400 giây).',
                );
                return;
              }
              Navigator.pop(c, (
                set.draw(
                  count,
                  shuffleQuestions: shuffle,
                  shuffleOptions: options,
                ),
                Duration(seconds: seconds),
              ));
            },
            child: const Text('Làm bài'),
          ),
        ],
      ),
    ),
  );
}

class QuizShelf extends ConsumerStatefulWidget {
  const QuizShelf(this.user, this.start, this.review, {super.key});
  final String user;
  final void Function(QuizSet) start;
  final void Function(QuizRecord) review;
  @override
  ConsumerState<QuizShelf> createState() => _QuizShelfState();
}

class _QuizShelfState extends ConsumerState<QuizShelf> {
  String? course, setId;
  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final sets = personalQuizzesProvider(user);
    final history = quizRecordsProvider(user);
    bool matches(QuizSet q) =>
        course == null || (q.courseId ?? 'none') == course;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Quiz cá nhân', style: Theme.of(context).textTheme.titleLarge),
        CoursePicker(
          user,
          course,
          (v) => setState(() {
            course = v;
            setId = null;
          }),
          filter: true,
        ),
        Wrap(
          spacing: 6,
          children: [
            FilledButton.icon(
              onPressed: () => editQuiz(context, user),
              icon: const Icon(Icons.add),
              label: const Text('Tạo Quiz'),
            ),
            OutlinedButton(
              onPressed: () async {
                try {
                  final decks = await ref.read(
                    flashcardDecksProvider(user).future,
                  );
                  if (!context.mounted) return;
                  final deck = await showModalBottomSheet<FlashcardDeck>(
                    context: context,
                    showDragHandle: true,
                    builder: (c) => SafeArea(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          if (decks.isEmpty)
                            const ListTile(title: Text('Chưa có bộ thẻ.')),
                          for (final d in decks)
                            ListTile(
                              title: Text(d.title),
                              subtitle: Text('${d.cards.length} thẻ'),
                              onTap: () => Navigator.pop(c, d),
                            ),
                        ],
                      ),
                    ),
                  );
                  if (context.mounted && deck != null) {
                    await editQuiz(context, user, deck: deck);
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Không tải được bộ thẻ.')),
                    );
                  }
                }
              },
              child: const Text('Từ Flashcard'),
            ),
          ],
        ),
        ref
            .watch(sets)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(sets),
                child: const Text('Tải lại Quiz'),
              ),
              data: (list) => Column(
                children: [
                  if (!list.any(matches))
                    const ListTile(title: Text('Chưa có Quiz cá nhân.')),
                  for (final q in list.where(matches))
                    Card(
                      child: ListTile(
                        title: Text(q.title),
                        subtitle: Text(
                          '${q.course ?? "Tự học"} · ${q.questions.length} câu',
                        ),
                        onTap: () => widget.start(q),
                        trailing: PopupMenuButton<String>(
                          onSelected: (a) async {
                            if (a == 'edit') {
                              await editQuiz(context, user, set: q);
                              return;
                            }
                            if (await confirmStudy(
                                  context,
                                  'Xóa “${q.title}”? Lịch sử vẫn được giữ.',
                                ) &&
                                context.mounted) {
                              try {
                                await ref
                                    .read(practiceStoreProvider)
                                    .remove(user, q.id);
                                if (mounted) ref.invalidate(sets);
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Không xóa được Quiz.'),
                                    ),
                                  );
                                }
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Chỉnh sửa'),
                            ),
                            PopupMenuItem(value: 'delete', child: Text('Xóa')),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ExpansionTile(
          title: const Text('Lịch sử Quiz'),
          children: [
            ref
                .watch(history)
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(history),
                    child: const Text('Tải lại lịch sử'),
                  ),
                  data: (records) {
                    final rows = records.where((r) => matches(r.set));
                    final names = {for (final r in rows) r.set.id: r.set.title};
                    if (rows.isEmpty) return const Text('Chưa có kết quả.');
                    return Column(
                      children: [
                        DropdownButton<String>(
                          isExpanded: true,
                          value: names.containsKey(setId) ? setId : '',
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('Tất cả bộ Quiz'),
                            ),
                            for (final n in names.entries)
                              DropdownMenuItem(
                                value: n.key,
                                child: Text(
                                  n.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (id) =>
                              setState(() => setId = id == '' ? null : id),
                        ),
                        for (final r in rows.where(
                          (r) => !names.containsKey(setId) || r.set.id == setId,
                        ))
                          ListTile(
                            title: Text(r.set.title),
                            subtitle: Text(
                              '${r.set.course ?? "Tự học"} · ${r.score.toStringAsFixed(2)}/10 · ${r.date.toString().substring(0, 16)}',
                            ),
                            onTap: () => widget.review(r),
                          ),
                      ],
                    );
                  },
                ),
          ],
        ),
        const SizedBox(height: 14),
        Text('Quiz mẫu', style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}
