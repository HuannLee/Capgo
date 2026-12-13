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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final progressColor = _progressColor(isDark);

    final userId = widget.userId;
    final provider = flashcardDecksProvider(userId);

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Thư viện Flashcard',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ref
          .watch(provider)
          .when(
            loading: () => Center(
              child: CircularProgressIndicator(color: primary),
            ),
            error: (_, _) => Center(
              child: TextButton(
                onPressed: () => ref.invalidate(provider),
                style: TextButton.styleFrom(foregroundColor: primary),
                child: const Text(
                  'Không tải được bộ thẻ. Thử lại',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  // Pill Search Bar
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    style: TextStyle(fontSize: 13.5, color: textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Tìm bộ thẻ, môn hoặc chủ đề',
                      hintStyle: TextStyle(color: hintText, fontSize: 13),
                      filled: true,
                      fillColor: softFill,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 19,
                        color: hintText,
                      ),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Xóa tìm kiếm',
                              onPressed: () => setState(_search.clear),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 17,
                                color: secondaryText,
                              ),
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(
                          color: primary.withValues(alpha: 0.5),
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Daily Review Hero Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: warmFill,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${due.length} thẻ đến hạn',
                                    style: TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.local_fire_department_outlined,
                                        size: 15,
                                        color: primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '$streak ngày ghi nhớ liên tiếp',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: borderColor),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.style_outlined,
                                size: 22,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: due.isEmpty
                              ? null
                              : () => _openReview(context, userId, due),
                          style: FilledButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: primaryOnFill,
                            minimumSize: const Size(double.infinity, 46),
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.style_outlined, size: 19),
                          label: const Text(
                            'Ôn tập hôm nay',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Decks Section Header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Bộ thẻ của bạn',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      Material(
                        color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => _createDeck(context),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                  color: primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Tạo bộ thẻ',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (matching.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          decks.isEmpty && _search.text.trim().isEmpty
                              ? 'Chưa có bộ thẻ. Tạo bộ thẻ để bắt đầu.'
                              : 'Không tìm thấy bộ thẻ phù hợp.',
                          style: TextStyle(
                            fontSize: 13,
                            color: secondaryText,
                          ),
                        ),
                      ),
                    ),

                  for (final deck in matching) ...[
                    const SizedBox(height: 10),
                    Material(
                      color: surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: borderColor),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) =>
                                _DeckScreen(userId: userId, deckId: deck.id),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      deck.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: secondaryText,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${deck.cards.length} thẻ · ${deck.retentionPercent}% ghi nhớ',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: secondaryText,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: deck.retentionPercent / 100,
                                  minHeight: 6,
                                  backgroundColor: softFill,
                                  color: progressColor,
                                ),
                              ),
                            ],
                          ),
                        ),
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

Color _progressColor(bool isDark) =>
    isDark ? AppColors.sage : AppColors.success;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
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
        elevation: 0,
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
              shape: const StadiumBorder(),
              onPressed: () => _edit(context, ref, deck.title),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Thêm thẻ',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: decks.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: primary),
        ),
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
                          style: TextStyle(
                            fontSize: 13,
                            color: secondaryText,
                          ),
                        )
                      else
                        FilledButton(
                          onPressed: () => _openReview(context, userId, [
                            for (final card in due)
                              (deckId: deckId, card: card),
                          ]),
                          style: FilledButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: primaryOnFill,
                            minimumSize: const Size(double.infinity, 44),
                            shape: const StadiumBorder(),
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
                                  _difficultyLabels[
                                      deck.cards[i].content.difficulty]!,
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
                            trailing: Icon(
                              Icons.edit_outlined,
                              size: 19,
                              color: secondaryText,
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return AlertDialog(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
      title: Text(
        'Tạo bộ thẻ',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: TextField(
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
              Navigator.pop(context, FlashcardDeck.validateTitle(_title.text));
            } on FormatException catch (error) {
              setState(() => _error = error.message);
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: primaryOnFill,
            shape: const StadiumBorder(),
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
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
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
                  shape: const StadiumBorder(),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final warmFill =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final progressColor = _progressColor(isDark);

    final done = _index >= widget.due.length;
    final card = done ? null : widget.due[_index].card.content;
    final nextReview = _nextReview;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(
          backgroundColor: canvas,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Ôn Flashcard',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: textPrimary,
            ),
          ),
        ),
        body: ListView(
          key: ValueKey(_index),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Progress Card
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
                    'Tiến độ ôn tập · $_index/${widget.due.length}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value:
                          widget.due.isEmpty ? 0 : _index / widget.due.length,
                      minHeight: 7,
                      backgroundColor: softFill,
                      color: progressColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            if (card != null) ...[
              // Flashcard Face Card
              Material(
                color: warmFill,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _saving
                      ? null
                      : () => setState(() => _flipped = !_flipped),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 190),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: borderColor),
                              ),
                              child: Text(
                                _flipped ? 'Mặt sau' : 'Mặt trước',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _flipped ? card.back : card.front,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                height: 1.4,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              if (!_flipped)
                FilledButton.icon(
                  onPressed: () => setState(() => _flipped = true),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: primaryOnFill,
                    minimumSize: const Size(double.infinity, 48),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.flip_rounded, size: 19),
                  label: const Text(
                    'Lật thẻ',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Bạn nhớ được bao nhiêu?',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Chọn một mức để sang thẻ tiếp theo.',
                        style: TextStyle(fontSize: 12.5, color: secondaryText),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (final entry in _ratingLabels.entries) ...[
                            if (entry.key != RecallRating.hard)
                              const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: _saving
                                    ? null
                                    : () => _rate(entry.key),
                                style: FilledButton.styleFrom(
                                  backgroundColor: switch (entry.key) {
                                    RecallRating.hard => AppColors.danger
                                        .withValues(alpha: isDark ? 0.22 : 0.14),
                                    RecallRating.fair => primary
                                        .withValues(alpha: isDark ? 0.22 : 0.14),
                                    RecallRating.remembered => AppColors.success
                                        .withValues(alpha: isDark ? 0.24 : 0.16),
                                  },
                                  foregroundColor: switch (entry.key) {
                                    RecallRating.hard => AppColors.danger,
                                    RecallRating.fair => primary,
                                    RecallRating.remembered => progressColor,
                                  },
                                  minimumSize: const Size(0, 42),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  entry.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() => _flipped = false),
                        style: TextButton.styleFrom(
                          foregroundColor: secondaryText,
                        ),
                        child: const Text(
                          'Xem mặt trước',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            if (nextReview != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      size: 17,
                      color: primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Thẻ vừa ôn sẽ đến hạn vào ${DateFormat('dd/MM/yyyy').format(nextReview)}.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (card == null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(
                          alpha: isDark ? 0.22 : 0.14,
                        ),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_rounded,
                        size: 28,
                        color: progressColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: primaryOnFill,
                        minimumSize: const Size(double.infinity, 46),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Hoàn tất ôn tập',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}