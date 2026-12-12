import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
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
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _createDeck(BuildContext context) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _DeckDialog(),
    );
    if (title == null || !context.mounted) return;
    final userId = widget.userId;
    try {
      await ref.read(flashcardRepositoryProvider).createDeck(userId, title);
      if (context.mounted) ref.invalidate(flashcardDecksProvider(userId));
    } catch (_) {
      if (context.mounted) _showSaveError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = widget.userId;
    final provider = flashcardDecksProvider(userId);
    final theme = Theme.of(context);
    final background = _background(theme);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: const Text('Thư viện Flashcard'),
      ),
      body: ref
          .watch(provider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Không tải được bộ thẻ. Thử lại'),
              ),
            ),
            data: (decks) {
              final matching = searchFlashcardDecks(decks, _search.text);
              final now = DateTime.now();
              final due = [
                for (final deck in decks)
                  for (final card in deck.due(now))
                    (deckId: deck.id, card: card),
              ]..sort((a, b) => a.card.nextReview.compareTo(b.card.nextReview));
              final streak = FlashcardDeck.rememberedStreak({
                for (final deck in decks) ...deck.rememberedDays,
              }, now);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Tìm bộ thẻ, môn hoặc chủ đề',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Xóa tìm kiếm',
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.clear),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PaperCard(
                    backgroundColor: _warmSurface(theme),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${due.length} thẻ đến hạn',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('$streak ngày ghi nhớ liên tiếp'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: due.isEmpty
                              ? null
                              : () => _openReview(context, userId, due),
                          icon: const Icon(Icons.style_outlined),
                          label: const Text('Ôn tập hôm nay'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Bộ thẻ của bạn',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _createDeck(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Tạo bộ thẻ'),
                      ),
                    ],
                  ),
                  if (matching.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        decks.isEmpty && _search.text.trim().isEmpty
                            ? 'Chưa có bộ thẻ. Tạo bộ thẻ để bắt đầu.'
                            : 'Không tìm thấy bộ thẻ phù hợp.',
                      ),
                    ),
                  for (final deck in matching) ...[
                    const SizedBox(height: 12),
                    PaperCard(
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              _DeckScreen(userId: userId, deckId: deck.id),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(deck.title, style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(
                            '${deck.cards.length} thẻ · ${deck.retentionPercent}% ghi nhớ',
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: deck.retentionPercent / 100,
                            color: _progressColor(theme),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
    );
  }
}

Color _background(ThemeData theme) => theme.brightness == Brightness.dark
    ? AppColors.darkBgMain
    : AppColors.bgSoft;

Color _warmSurface(ThemeData theme) => theme.brightness == Brightness.dark
    ? AppColors.darkSurfaceElevated
    : AppColors.bgWarm;

Color _progressColor(ThemeData theme) =>
    theme.brightness == Brightness.dark ? AppColors.sage : AppColors.success;

typedef _DueCard = ({String deckId, StudyFlashcard card});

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
    final provider = flashcardDecksProvider(userId);
    final decks = ref.watch(provider);
    final deck = decks.valueOrNull
        ?.where((deck) => deck.id == deckId)
        .firstOrNull;
    final theme = Theme.of(context);
    final background = _background(theme);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: Text(deck?.title ?? 'Bộ thẻ'),
      ),
      floatingActionButton: deck == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _edit(context, ref, deck.title),
              icon: const Icon(Icons.add),
              label: const Text('Thêm thẻ'),
            ),
      body: decks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Không tải được thẻ. Thử lại'),
          ),
        ),
        data: (_) {
          if (deck == null) {
            return const Center(child: Text('Không tìm thấy bộ thẻ.'));
          }
          final now = DateTime.now();
          final due = deck.due(now);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              PaperCard(
                backgroundColor: _warmSurface(theme),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_deckSummary(deck)),
                    const SizedBox(height: 12),
                    if (due.isEmpty)
                      Text(
                        deck.cards.isEmpty
                            ? 'Thêm thẻ để bắt đầu ôn.'
                            : 'Đã ôn hết thẻ đến hạn.',
                      )
                    else
                      FilledButton(
                        onPressed: () => _openReview(context, userId, [
                          for (final card in due) (deckId: deckId, card: card),
                        ]),
                        child: const Text('Ôn thẻ đến hạn'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final card in deck.cards)
                ListTile(
                  title: Text(
                    card.content.front,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      _difficultyLabels[card.content.difficulty]!,
                      ...card.content.tags,
                      card.isDue(now)
                          ? 'Đến hạn'
                          : 'Ôn ${DateFormat('dd/MM/yyyy').format(card.nextReview)}',
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _edit(context, ref, deck.title, card),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DeckDialog extends StatefulWidget {
  const _DeckDialog();

  @override
  State<_DeckDialog> createState() => _DeckDialogState();
}

class _DeckDialogState extends State<_DeckDialog> {
  final _title = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Tạo bộ thẻ'),
    content: TextField(
      controller: _title,
      autofocus: true,
      decoration: InputDecoration(labelText: 'Tên bộ thẻ', errorText: _error),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () {
          try {
            Navigator.pop(context, FlashcardDeck.validateTitle(_title.text));
          } on FormatException catch (error) {
            setState(() => _error = error.message);
          }
        },
        child: const Text('Lưu bộ thẻ'),
      ),
    ],
  );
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = _background(theme);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: background,
        title: const Text('Biên tập Flashcard'),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.deckTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              for (final (label, controller) in [
                ('Mặt trước', _front),
                ('Mặt sau', _back),
              ]) ...[
                PaperCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(label, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: controller,
                        decoration: InputDecoration(
                          hintText: 'Nhập nội dung $label',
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
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _tags,
                      decoration: const InputDecoration(
                        labelText: 'Nhãn, phân cách bằng dấu phẩy',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<FlashcardDifficulty>(
                      initialValue: _difficulty,
                      decoration: const InputDecoration(labelText: 'Độ khó'),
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
              const SizedBox(height: 16),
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
                child: const Text('Lưu thẻ'),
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
    final card = done ? null : widget.due[_index].card.content;
    final nextReview = _nextReview;
    final theme = Theme.of(context);
    final background = _background(theme);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: background,
          title: const Text('Ôn Flashcard'),
        ),
        body: ListView(
          key: ValueKey(_index),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            PaperCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tiến độ ôn tập · $_index/${widget.due.length}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: widget.due.isEmpty ? 0 : _index / widget.due.length,
                    color: _progressColor(theme),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (card != null) ...[
              PaperCard(
                backgroundColor: _warmSurface(theme),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 148),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _flipped ? 'Mặt sau' : 'Mặt trước',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _flipped ? card.back : card.front,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (!_flipped)
                FilledButton.icon(
                  onPressed: () => setState(() => _flipped = true),
                  icon: const Icon(Icons.flip),
                  label: const Text('Lật thẻ'),
                )
              else
                PaperCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Bạn nhớ được bao nhiêu?',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      const Text('Chọn một mức để sang thẻ tiếp theo.'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final entry in _ratingLabels.entries)
                            FilledButton.tonal(
                              onPressed: _saving
                                  ? null
                                  : () => _rate(entry.key),
                              child: Text(entry.value),
                            ),
                        ],
                      ),
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() => _flipped = false),
                        child: const Text('Xem mặt trước'),
                      ),
                    ],
                  ),
                ),
            ],
            if (nextReview != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Thẻ vừa ôn sẽ đến hạn vào ${DateFormat('dd/MM/yyyy').format(nextReview)}.',
                ),
              ),
            if (card == null)
              FilledButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Hoàn tất ôn tập'),
              ),
          ],
        ),
      ),
    );
  }
}
