import '../widgets/study_ui.dart';
import '../widgets/practice_widgets.dart';
import 'quiz_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/flashcards.dart';
import '../providers/practice_providers.dart';

const _difficultyLabels = {
  FlashcardDifficulty.easy: 'Dễ',
  FlashcardDifficulty.medium: 'Vừa',
  FlashcardDifficulty.hard: 'Khó',
};
const _ratingLabels = {
  RecallRating.hard: 'Khó',
  RecallRating.fair: 'Tạm ổn',
  RecallRating.remembered: 'Đã nhớ',
};

class FlashcardLibraryScreen extends ConsumerStatefulWidget {
  const FlashcardLibraryScreen({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<FlashcardLibraryScreen> createState() =>
      _FlashcardLibraryScreenState();
}

class _FlashcardLibraryScreenState
    extends ConsumerState<FlashcardLibraryScreen> {
  String? _filter;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _createDeck(BuildContext context) async {
    final title = await showDialog<(String, String?)>(
      context: context,
      builder: (_) => _DeckDialog(widget.userId),
    );
    if (title == null || !context.mounted) return;
    final userId = widget.userId;
    try {
      await ref
          .read(flashcardRepositoryProvider)
          .createDeck(userId, title.$1, courseId: title.$2);
      if (context.mounted) ref.invalidate(flashcardDecksProvider(userId));
    } catch (_) {
      if (context.mounted) _showSaveError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = widget.userId;
    final provider = flashcardDecksProvider(userId);
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar(
        'Thư viện Flashcard',
        actions: [
          IconButton(
            tooltip: 'Lọc môn học',
            icon: Badge(
              isLabelVisible: _filter != null,
              child: const Icon(Icons.tune),
            ),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (sheet) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: CoursePicker(userId, _filter, (v) {
                    setState(() => _filter = v);
                    Navigator.pop(sheet);
                  }, filter: true),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ref
            .watch(provider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Không tải được thẻ. Thử lại'),
                ),
              ),
              data: (decks) {
                final matching = searchFlashcardDecks(decks, _search.text)
                    .where(
                      (d) =>
                          _filter == null || (d.courseId ?? 'none') == _filter,
                    )
                    .toList();
                final now = DateTime.now();
                final due =
                    [
                      for (final deck in matching)
                        for (final card in deck.due(now))
                          (deckId: deck.id, deckName: deck.title, card: card),
                    ]..sort(
                      (a, b) => a.card.nextReview.compareTo(b.card.nextReview),
                    );
                final streak = FlashcardDeck.rememberedStreak({
                  for (final deck in decks) ...deck.rememberedDays,
                }, now);
                final courses = ref
                    .watch(courseChoicesProvider(userId))
                    .valueOrNull;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                  children: [
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration:
                          academicField(
                            context,
                            'Tìm bộ thẻ, nhãn hoặc câu hỏi',
                          ).copyWith(
                            fillColor: context.paper,
                            labelStyle: TextStyle(
                              fontSize: 13,
                              color: context.muted,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            suffixIcon: _search.text.isEmpty
                                ? const Icon(Icons.search)
                                : IconButton(
                                    tooltip: 'Xóa tìm kiếm',
                                    icon: const Icon(Icons.close),
                                    onPressed: () => setState(_search.clear),
                                  ),
                          ),
                    ),
                    const SizedBox(height: 18),
                    StudyBox(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Text(
                            'ĐẾN HẠN HÔM NAY',
                            style: strong.copyWith(
                              color: context.coffee,
                              fontSize: 12,
                            ),
                          ),
                          spreadStudy(
                            Text(
                              '${due.length} thẻ',
                              style: heading.copyWith(fontSize: 32),
                            ),
                            Text(
                              'Chuỗi $streak ngày',
                              style: strong.copyWith(
                                color: context.olive,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          FilledButton(
                            style: context.mainStyle,
                            onPressed: due.isEmpty
                                ? null
                                : () => _openReview(context, userId, due),
                            child: const Text('Bắt đầu ôn'),
                          ),
                        ],
                      ),
                      fill: context.sand,
                      height: 168,
                    ),
                    const SizedBox(height: 20),
                    spreadStudy(
                      const Text('Bộ thẻ của bạn', style: heading),
                      TextButton(
                        onPressed: () => _createDeck(context),
                        child: const Text('+ Tạo bộ thẻ'),
                      ),
                    ),
                    if (matching.isEmpty)
                      Text(
                        decks.isEmpty
                            ? 'Chưa có bộ thẻ.'
                            : 'Không tìm thấy bộ thẻ phù hợp.',
                      ),
                    for (final deck in matching)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 10),
                        child: StudyBox(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            spacing: 10,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      deck.title,
                                      style: strong.copyWith(fontSize: 16),
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right, size: 17),
                                ],
                              ),
                              if (courses?[deck.courseId] case final name?)
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.muted,
                                  ),
                                ),
                              spreadStudy(
                                Text(
                                  '${deck.cards.length} thẻ · ${deck.due(now).length} cần ôn',
                                  style: TextStyle(
                                    color: context.muted,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Đã nhớ ${deck.retentionPercent}%',
                                  style: strong.copyWith(
                                    color: context.olive,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              studyLine(context, deck.retentionPercent / 100),
                            ],
                          ),
                          height: 116,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  _DeckScreen(userId: userId, deckId: deck.id),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
      ),
    );
  }
}

typedef _DueCard = ({String deckId, String deckName, StudyFlashcard card});

void _openReview(BuildContext context, String userId, List<_DueCard> due) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => _ReviewScreen(userId: userId, due: due),
    ),
  );
}

String _deckSummary(FlashcardDeck deck) {
  final now = DateTime.now();
  return '${deck.due(now).length} đến hạn · ${deck.streak(now)} ngày ghi nhớ liên tiếp · ${deck.retentionPercent}% ghi nhớ';
}

void _showSaveError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Không lưu được thay đổi. Vui lòng thử lại.')),
  );
}

class _DeckScreen extends ConsumerWidget {
  const _DeckScreen({required this.userId, required this.deckId});
  final String userId;
  final String deckId;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    String deckTitle, [
    StudyFlashcard? card,
  ]) async {
    final content = await Navigator.of(context).push<FlashcardContent>(
      MaterialPageRoute(
        builder: (_) => _CardEditor(deckTitle: deckTitle, card: card),
      ),
    );
    if (content == null || !context.mounted) return;
    try {
      await ref
          .read(flashcardRepositoryProvider)
          .saveCard(userId, deckId, content, cardId: card?.id);
      if (context.mounted) ref.invalidate(flashcardDecksProvider(userId));
    } catch (_) {
      if (context.mounted) _showSaveError(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = context.page;
    final surface = context.paper;
    final warmFill = isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = context.line;
    final primary = context.coffee;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final provider = flashcardDecksProvider(userId);
    final decks = ref.watch(provider);
    final deck = decks.valueOrNull
        ?.where((deck) => deck.id == deckId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        elevation: 0,
        actions: [
          if (deck != null)
            PopupMenuButton<String>(
              onSelected: (action) async {
                if (action == 'quiz') {
                  await editQuiz(context, userId, deck: deck);
                  return;
                }
                try {
                  final repo = ref.read(flashcardRepositoryProvider);
                  if (action == 'edit') {
                    final data = await showDialog<(String, String?)>(
                      context: context,
                      builder: (_) => _DeckDialog(userId, deck: deck),
                    );
                    if (data == null) return;
                    await repo.createDeck(
                      userId,
                      data.$1,
                      deckId: deck.id,
                      courseId: data.$2,
                    );
                  } else {
                    if (!await confirmStudy(
                      context,
                      'Xóa bộ thẻ và các thẻ bên trong?',
                    )) {
                      return;
                    }
                    await repo.remove(userId, deck.id);
                  }
                  if (context.mounted) {
                    ref.invalidate(provider);
                    if (action == 'delete') Navigator.pop(context);
                  }
                } catch (_) {
                  if (context.mounted) _showSaveError(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'quiz', child: Text('Tạo Quiz từ bộ thẻ')),
                PopupMenuItem(value: 'edit', child: Text('Sửa bộ thẻ')),
                PopupMenuItem(value: 'delete', child: Text('Xóa bộ thẻ')),
              ],
            ),
        ],
        title: Text(
          deck?.title ?? 'Bộ thẻ',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      floatingActionButton: deck == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: primary,
              foregroundColor: primaryOnFill,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onPressed: () => _edit(context, ref, deck.title),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Thêm thẻ',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: decks.when(
        loading: () => Center(child: CircularProgressIndicator(color: primary)),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(provider),
            style: TextButton.styleFrom(foregroundColor: primary),
            child: const Text(
              'Không tải được thẻ. Thử lại',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        data: (_) {
          if (deck == null) {
            return Center(
              child: Text(
                'Không tìm thấy bộ thẻ.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            );
          }
          final now = DateTime.now();
          final due = deck.due(now);
          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 92),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: warmFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _deckSummary(deck),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (due.isEmpty)
                        Text(
                          deck.cards.isEmpty
                              ? 'Thêm thẻ để bắt đầu ôn.'
                              : 'Đã ôn hết thẻ đến hạn.',
                          style: TextStyle(fontSize: 13, color: secondaryText),
                        )
                      else
                        FilledButton(
                          onPressed: () => _openReview(context, userId, [
                            for (final card in due)
                              (
                                deckId: deckId,
                                deckName: deck.title,
                                card: card,
                              ),
                          ]),
                          style: FilledButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: primaryOnFill,
                            minimumSize: const Size(double.infinity, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Ôn thẻ đến hạn',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (deck.cards.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Material(
                    color: surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: borderColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < deck.cards.length; i++) ...[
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
                              deck.cards[i].content.front,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                [
                                  _difficultyLabels[deck
                                      .cards[i]
                                      .content
                                      .difficulty]!,
                                  ...deck.cards[i].content.tags,
                                  deck.cards[i].isDue(now)
                                      ? 'Đến hạn'
                                      : 'Ôn ${DateFormat('dd/MM/yyyy').format(deck.cards[i].nextReview)}',
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: deck.cards[i].isDue(now)
                                      ? primary
                                      : secondaryText,
                                ),
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Xóa thẻ',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                final card = deck.cards[i];
                                if (!await confirmStudy(
                                      context,
                                      'Xóa thẻ này?',
                                    ) ||
                                    !context.mounted) {
                                  return;
                                }
                                try {
                                  await ref
                                      .read(flashcardRepositoryProvider)
                                      .remove(userId, deck.id, cardId: card.id);
                                  if (context.mounted) ref.invalidate(provider);
                                } catch (_) {
                                  if (context.mounted) _showSaveError(context);
                                }
                              },
                            ),
                            onTap: () =>
                                _edit(context, ref, deck.title, deck.cards[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DeckDialog extends StatefulWidget {
  const _DeckDialog(this.user, {this.deck});
  final String user;
  final FlashcardDeck? deck;

  @override
  State<_DeckDialog> createState() => _DeckDialogState();
}

class _DeckDialogState extends State<_DeckDialog> {
  late String? _course = widget.deck?.courseId;
  late final _title = TextEditingController(text: widget.deck?.title);
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = context.paper;
    final softFill = isDark
        ? AppColors.darkSurfaceElevated
        : const Color(0xFFF2EAE0);
    final borderColor = context.line;
    final primary = context.coffee;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      title: Text(
        widget.deck == null ? 'Tạo bộ thẻ' : 'Sửa bộ thẻ',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CoursePicker(
              widget.user,
              _course,
              (v) => setState(() => _course = v),
            ),
            TextField(
              controller: _title,
              autofocus: true,
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: InputDecoration(
                labelText: 'Tên bộ thẻ',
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
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: secondaryText),
          child: const Text(
            'Hủy',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        FilledButton(
          onPressed: () {
            try {
              Navigator.pop(context, (
                FlashcardDeck.validateTitle(_title.text),
                _course,
              ));
            } on FormatException catch (error) {
              setState(() => _error = error.message);
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: primaryOnFill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'Lưu bộ thẻ',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _CardEditor extends StatefulWidget {
  const _CardEditor({required this.deckTitle, this.card});
  final String deckTitle;
  final StudyFlashcard? card;

  @override
  State<_CardEditor> createState() => _CardEditorState();
}

class _CardEditorState extends State<_CardEditor> {
  final _form = GlobalKey<FormState>();
  late final _front = TextEditingController(text: widget.card?.content.front);
  late final _back = TextEditingController(text: widget.card?.content.back);
  late final _tags = TextEditingController(
    text: widget.card?.content.tags.join(', '),
  );
  late var _difficulty =
      widget.card?.content.difficulty ?? FlashcardDifficulty.medium;

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    _tags.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    String? labelText,
    String? hintText,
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
    final canvas = context.page;
    final surface = context.paper;
    final softFill = isDark
        ? AppColors.darkSurfaceElevated
        : const Color(0xFFF2EAE0);
    final borderColor = context.line;
    final primary = context.coffee;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.textPrimary;
    final secondaryText = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        elevation: 0,
        title: Text(
          'Biên tập Flashcard',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 14),
                child: Text(
                  widget.deckTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: textPrimary,
                  ),
                ),
              ),
              for (final (label, controller) in [
                ('Mặt trước', _front),
                ('Mặt sau', _back),
              ]) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: controller,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        decoration: _fieldDecoration(
                          hintText: 'Nhập nội dung $label',
                          fillColor: softFill,
                          borderColor: borderColor,
                          primary: primary,
                          secondaryText: secondaryText,
                        ),
                        minLines: 2,
                        maxLines: 5,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Nhập nội dung $label.'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _tags,
                      style: TextStyle(fontSize: 14, color: textPrimary),
                      decoration: _fieldDecoration(
                        labelText: 'Nhãn, phân cách bằng dấu phẩy',
                        fillColor: softFill,
                        borderColor: borderColor,
                        primary: primary,
                        secondaryText: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<FlashcardDifficulty>(
                      initialValue: _difficulty,
                      dropdownColor: surface,
                      style: TextStyle(fontSize: 14, color: textPrimary),
                      decoration: _fieldDecoration(
                        labelText: 'Độ khó',
                        fillColor: softFill,
                        borderColor: borderColor,
                        primary: primary,
                        secondaryText: secondaryText,
                      ),
                      items: [
                        for (final entry in _difficultyLabels.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _difficulty = value);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () {
                  if (!_form.currentState!.validate()) return;
                  Navigator.pop(
                    context,
                    FlashcardContent(
                      front: _front.text,
                      back: _back.text,
                      tags: _tags.text.split(','),
                      difficulty: _difficulty,
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: primaryOnFill,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Lưu thẻ',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewScreen extends ConsumerStatefulWidget {
  const _ReviewScreen({required this.userId, required this.due});
  final String userId;
  final List<_DueCard> due;

  @override
  ConsumerState<_ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<_ReviewScreen> {
  var _index = 0;
  var _flipped = false;
  var _saving = false;
  DateTime? _nextReview;
  RecallRating? choice;
  Future<void> _rate(RecallRating rating) async {
    if (_saving) return;
    final now = DateTime.now();
    final card = widget.due[_index];
    setState(() => _saving = true);
    try {
      await ref
          .read(flashcardRepositoryProvider)
          .rate(widget.userId, card.deckId, card.card.id, rating, now);
      if (!mounted) return;
      ref.invalidate(flashcardDecksProvider(widget.userId));
      setState(() {
        _index++;
        choice = null;
        _flipped = false;
        _nextReview = rating.nextReview(now);
      });
    } catch (_) {
      if (mounted) _showSaveError(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _index >= widget.due.length;
    final item = done ? null : widget.due[_index];
    final count = widget.due.length;
    final rating = choice;
    void flip() => setState(() => _flipped = !_flipped);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: context.page,
        appBar: context.studyBar('Ôn tập flashcard'),
        bottomNavigationBar: studyFooter(
          context,
          done
              ? 'Hoàn tất ôn tập'
              : !_flipped
              ? 'Lật thẻ'
              : _saving
              ? 'Đang lưu…'
              : _index + 1 == count
              ? 'Hoàn thành'
              : 'Thẻ tiếp theo →',
          done
              ? () => Navigator.pop(context)
              : !_flipped
              ? flip
              : _saving || rating == null
              ? null
              : () => _rate(rating),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            key: ValueKey(_index),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (item == null)
                  StudyBox(
                    Column(
                      children: [
                        const Icon(Icons.check_circle_outline, size: 46),
                        sectionTitle('Đã ôn $count thẻ'),
                        if (_nextReview != null)
                          Text(
                            'Thẻ vừa ôn sẽ đến hạn vào ${DateFormat("dd/MM/yyyy").format(_nextReview!)}.',
                          ),
                      ],
                    ),
                    fill: context.leaf,
                  )
                else ...[
                  spreadStudy(
                    Text(item.deckName, style: strong),
                    Text(
                      'Thẻ ${_index + 1} / $count',
                      style: strong.copyWith(
                        color: context.coffee,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  studyLine(context, (_index + 1) / count),
                  const SizedBox(height: 34),
                  StudyBox(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: 22,
                      children: [
                        Text(
                          _flipped ? 'ĐÁP ÁN' : 'CÂU HỎI',
                          style: strong.copyWith(
                            fontSize: 12,
                            color: _flipped ? context.olive : context.coffee,
                          ),
                        ),
                        Text(
                          _flipped
                              ? item.card.content.back
                              : item.card.content.front,
                          textAlign: TextAlign.center,
                          style: heading.copyWith(
                            fontSize: _flipped ? 21 : 25,
                            height: 1.45,
                          ),
                        ),
                        Text(
                          _flipped ? 'Xem lại câu hỏi' : 'Chạm để lật thẻ',
                          style: strong.copyWith(color: context.coffee),
                        ),
                      ],
                    ),
                    padding: 32,
                    height: 337,
                    fill: _flipped ? context.leaf : context.sand,
                    onTap: _saving ? null : flip,
                  ),
                  if (!_flipped)
                    Padding(
                      padding: const EdgeInsets.only(top: 56),
                      child: Text(
                        'Hãy thử trả lời trước khi lật thẻ.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.muted),
                      ),
                    )
                  else ...[
                    const SizedBox(height: 40),
                    const Text('Bạn nhớ được bao nhiêu?', style: heading),
                    const SizedBox(height: 14),
                    AcademicTabs(
                      _ratingLabels.values.toList(),
                      rating?.index ?? -1,
                      (i) {
                        if (!_saving) {
                          setState(() => choice = RecallRating.values[i]);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    if (rating != null)
                      Text(
                        'Thẻ này sẽ được ôn lại sau ${rating.days} ngày.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.muted),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
