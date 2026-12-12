import 'dart:isolate';
import 'dart:math' as math;

class ChatMessageInput {
  final String id;
  final String senderName;
  final String content;
  final String messageType;
  final String? fileName;
  final int mediaCount;
  final DateTime createdAt;
  final bool isPinned;
  final bool isFromMe;

  const ChatMessageInput({
    required this.id,
    required this.senderName,
    required this.content,
    this.messageType = 'text',
    this.fileName,
    this.mediaCount = 0,
    required this.createdAt,
    this.isPinned = false,
    this.isFromMe = false,
  });
}

class ExtractedChatSchedule {
  final String title;
  final String timeLabel;
  final DateTime suggestedStart;
  final String sourceSender;
  final String sourceExcerpt;

  const ExtractedChatSchedule({
    required this.title,
    required this.timeLabel,
    required this.suggestedStart,
    required this.sourceSender,
    required this.sourceExcerpt,
  });
}

class ChatAiSummaryResult {
  final String conversationTitle;
  final int analyzedCount;
  final int unreadCount;
  final List<String> keyPoints;
  final List<String> actionItems;
  final List<ExtractedChatSchedule> schedules;
  final List<String> sharedFiles;
  final int sharedImagesCount;
  final List<String> activeParticipants;
  final double confidence;
  final int latencyMs;
  final String engineLabel;
  final List<String> smartReplies;

  const ChatAiSummaryResult({
    required this.conversationTitle,
    required this.analyzedCount,
    required this.unreadCount,
    required this.keyPoints,
    required this.actionItems,
    required this.schedules,
    required this.sharedFiles,
    required this.sharedImagesCount,
    required this.activeParticipants,
    required this.confidence,
    required this.latencyMs,
    this.engineLabel = 'On-Device TextRank NLP · Isolate',
    required this.smartReplies,
  });

  String toFormattedSummaryText() {
    final buf = StringBuffer()
      ..writeln('Tóm tắt hội thoại: $conversationTitle ($analyzedCount tin nhắn)');

    if (keyPoints.isNotEmpty) {
      buf.writeln('\n• Ý chính:');
      for (final point in keyPoints) {
        buf.writeln('  - $point');
      }
    }
    if (actionItems.isNotEmpty) {
      buf.writeln('\n• Việc cần làm / Quyết định:');
      for (final action in actionItems) {
        buf.writeln('  - $action');
      }
    }
    if (schedules.isNotEmpty) {
      buf.writeln('\n• Lịch hẹn / Deadline:');
      for (final s in schedules) {
        buf.writeln('  - ${s.title} (${s.timeLabel})');
      }
    }
    if (sharedFiles.isNotEmpty || sharedImagesCount > 0) {
      buf.writeln('\n• Tài liệu & Ảnh đã chia sẻ:');
      if (sharedFiles.isNotEmpty) {
        buf.writeln('  - Tài liệu: ${sharedFiles.join(', ')}');
      }
      if (sharedImagesCount > 0) {
        buf.writeln('  - $sharedImagesCount ảnh');
      }
    }
    return buf.toString().trim();
  }
}

/// Engine NLP On-Device chạy 100% Offline trên Background Isolate (Tuần 11 - Edge AI).
/// Kết hợp TF-IDF + Cosine Similarity + TextRank + Heuristic Regex Extraction.
class ChatAiSummarizer {
  static Future<ChatAiSummaryResult> summarizeAsync({
    required String conversationTitle,
    required List<ChatMessageInput> messages,
    int unreadCount = 0,
    DateTime? referenceNow,
  }) async {
    final sw = Stopwatch()..start();
    final ref = referenceNow ?? DateTime.now();
    final computed = await Isolate.run(
      () => _runPipeline(
        conversationTitle: conversationTitle,
        messages: messages,
        unreadCount: unreadCount,
        referenceNow: ref,
      ),
    );
    sw.stop();
    return ChatAiSummaryResult(
      conversationTitle: computed.conversationTitle,
      analyzedCount: computed.analyzedCount,
      unreadCount: computed.unreadCount,
      keyPoints: computed.keyPoints,
      actionItems: computed.actionItems,
      schedules: computed.schedules,
      sharedFiles: computed.sharedFiles,
      sharedImagesCount: computed.sharedImagesCount,
      activeParticipants: computed.activeParticipants,
      confidence: computed.confidence,
      latencyMs: math.max(sw.elapsedMilliseconds, computed.latencyMs),
      engineLabel: computed.engineLabel,
      smartReplies: computed.smartReplies,
    );
  }

  static ChatAiSummaryResult summarizeSync({
    required String conversationTitle,
    required List<ChatMessageInput> messages,
    int unreadCount = 0,
    DateTime? referenceNow,
  }) {
    return _runPipeline(
      conversationTitle: conversationTitle,
      messages: messages,
      unreadCount: unreadCount,
      referenceNow: referenceNow ?? DateTime.now(),
    );
  }

  static List<String> generateSmartReplies(List<ChatMessageInput> messages) {
    if (messages.isEmpty) {
      return const [
        'Chào mọi người nhé!',
        'Okie mình đã nắm thông tin.',
        'Có gì mới nhắn vào nhóm nha.',
      ];
    }

    ChatMessageInput? target;
    for (var i = messages.length - 1; i >= 0; i--) {
      final m = messages[i];
      if (m.messageType == 'system') continue;
      if (!m.isFromMe) {
        target = m;
        break;
      }
      target ??= m;
    }
    target ??= messages.last;

    final lower = target.content.toLowerCase();

    if (target.messageType == 'file' ||
        (target.fileName != null && target.fileName!.isNotEmpty)) {
      return const [
        'Cảm ơn cậu, mình tải về xem ngay!',
        'Mình đã nhận file rồi nhé.',
        'Để mình đọc qua rồi góp ý thêm.',
      ];
    }

    if (target.messageType == 'image' || target.mediaCount > 0) {
      return const [
        'Ảnh rõ nét lắm, cảm ơn cậu!',
        'Mình xem được ảnh rồi nhé.',
        'Okie, để mình lưu lại phần này.',
      ];
    }

    if (_hasScheduleCue(lower)) {
      return const [
        'Okie, đúng giờ đó mình có mặt nhé!',
        'Mình đã note lịch này lại rồi.',
        'Nhắc mọi người chuẩn bị trước nha.',
      ];
    }

    if (_hasActionOrDecisionCue(lower)) {
      return const [
        'Chốt phương án này nhé!',
        'Okie để mình xử lý phần này cho.',
        'Hoàn thành xong mình báo lại nhóm ngay.',
      ];
    }

    if (lower.contains('?') ||
        lower.contains('không') ||
        lower.contains('chưa') ||
        lower.contains('nhé') ||
        lower.contains('nha') ||
        lower.contains('được không') ||
        lower.contains('ai ')) {
      return const [
        'Được nha cậu, mình đồng ý!',
        'Để mình kiểm tra lại rồi nhắn ngay.',
        'Chờ mình vài phút nhé!',
      ];
    }

    if (lower.contains('cảm ơn') ||
        lower.contains('thanks') ||
        lower.contains('tks')) {
      return const [
        'Không có chi đâu cậu!',
        'Có gì cần hỗ trợ cứ nhắn nha.',
        'Cùng cố gắng hoàn thành sớm nhé!',
      ];
    }

    return const [
      'Okie mình nắm rõ rồi nhé!',
      'Chuẩn luôn cậu ơi.',
      'Để mình theo dõi thêm tiến độ nhé.',
    ];
  }
}

const Set<String> _viStopWords = {
  'và',
  'của',
  'là',
  'có',
  'cho',
  'được',
  'trong',
  'với',
  'nhé',
  'nha',
  'ạ',
  'ơi',
  'nè',
  'mình',
  'cậu',
  'bạn',
  'tớ',
  'tui',
  'mọi',
  'người',
  'cái',
  'này',
  'kia',
  'đó',
  'thì',
  'mà',
  'để',
  'nhưng',
  'vì',
  'nếu',
  'khi',
  'rồi',
  'đã',
  'sẽ',
  'đang',
  'không',
  'chưa',
  'lại',
  'cũng',
  'rất',
  'quá',
  'lắm',
  'hơn',
  'nữa',
  'vậy',
  'nhỉ',
  'ha',
  'à',
  'ừ',
  'ờ',
  'các',
  'những',
  'một',
  'hai',
  'ba',
  'vào',
  'ra',
  'lên',
  'xuống',
  'trên',
  'dưới',
  'hay',
  'hoặc',
  'nên',
  'cần',
  'phải',
  'luôn',
  'xong',
  'rùi',
  'đây',
  'đấy',
  'thế',
  'sao',
  'gì',
  'ai',
  'đâu',
  'lúc',
  'tới',
  'đi',
  'làm',
  'xem',
};

const Set<String> _chitchatOnly = {
  'ok',
  'okie',
  'oke',
  'oki',
  'okila',
  'ừ',
  'ừm',
  'ờ',
  'uh',
  'uhm',
  'haha',
  'hihi',
  'hehe',
  'kkk',
  'hi',
  'hello',
  'chào',
  'vâng',
  'dạ',
  'tks',
  'tk',
  'thanks',
  'thank you',
  'cảm ơn',
  'cam on',
  'yên tâm',
  'được',
  'tuyệt',
};

const List<String> _priorityKeywords = [
  'chốt',
  'deadline',
  'hạn',
  'nộp',
  'họp',
  'gặp',
  'lịch',
  'phụ trách',
  'phân công',
  'thi',
  'kiểm tra',
  'slide',
  'báo cáo',
  'prototype',
  'tài liệu',
  'cập nhật',
  'push',
  'merge',
  'fix',
  'gửi',
  'bài tập',
  'nhớ',
  'thuyết trình',
  'bảo vệ',
];

const List<String> _actionKeywords = [
  'chốt',
  'nộp',
  'phụ trách',
  'phân công',
  'nhớ',
  'chuẩn bị',
  'tổng hợp',
  'kiểm tra',
  'test',
  'push',
  'merge',
  'fix',
  'cập nhật',
  'gửi',
  'hoàn thành',
  'làm phần',
];

final RegExp _tokenRegex = RegExp(r'[\p{L}\p{N}]+', unicode: true);
final RegExp _timeRegex = RegExp(
  r'(?:^|\s|lúc|trước|vào|từ)\s*(\d{1,2})\s*(?::|h|giờ)\s*(\d{2})?(?=\s|$|[,.!?])',
  caseSensitive: false,
);
final RegExp _dateRegex = RegExp(r'\b(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?\b');

ChatAiSummaryResult _runPipeline({
  required String conversationTitle,
  required List<ChatMessageInput> messages,
  required int unreadCount,
  required DateTime referenceNow,
}) {
  final sw = Stopwatch()..start();

  final ordered = List<ChatMessageInput>.from(messages)
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  final participants = <String>{};
  final sharedFiles = <String>{};
  var sharedImagesCount = 0;

  for (final m in ordered) {
    final sender = m.senderName.trim();
    if (sender.isNotEmpty) participants.add(sender);
    final fn = m.fileName?.trim();
    if (fn != null && fn.isNotEmpty) sharedFiles.add(fn);
    if (m.messageType == 'image' || m.mediaCount > 0) {
      sharedImagesCount += m.mediaCount > 0 ? m.mediaCount : 1;
    }
  }

  final candidates = <_CandidateDoc>[];
  for (var i = 0; i < ordered.length; i++) {
    final m = ordered[i];
    if (m.messageType == 'system') continue;
    final cleanText = _buildCandidateText(m);
    if (cleanText.isEmpty) continue;
    final tokens = _tokenize(cleanText);
    if (tokens.isEmpty && m.fileName == null) continue;
    candidates.add(
      _CandidateDoc(
        index: i,
        message: m,
        text: cleanText,
        tokens: tokens,
      ),
    );
  }

  final keyPoints = <String>[];
  if (candidates.isNotEmpty) {
    final scores = _scoreWithTextRank(candidates);
    final ranked = List<int>.generate(candidates.length, (i) => i)
      ..sort((a, b) => scores[b].compareTo(scores[a]));

    final picked = <int>[];
    final maxPoints = math.min(4, candidates.length);
    final tfidf = _buildTfIdfVectors(candidates);

    for (final idx in ranked) {
      if (picked.length >= maxPoints) break;
      final tooSimilar = picked.any(
        (existingIdx) => _cosineSimilarity(tfidf[idx], tfidf[existingIdx]) > 0.72,
      );
      if (!tooSimilar) {
        picked.add(idx);
      }
    }
    if (picked.isEmpty) picked.add(ranked.first);
    picked.sort();

    for (final idx in picked) {
      final doc = candidates[idx];
      final sender = doc.message.senderName.trim().isEmpty
          ? 'Thành viên'
          : doc.message.senderName.trim();
      final text = _truncate(doc.text, 145);
      keyPoints.add('$sender: $text');
    }
  }

  final actionItems = _extractActionItems(ordered);
  final schedules = _extractSchedules(ordered, referenceNow);
  final smartReplies = ChatAiSummarizer.generateSmartReplies(ordered);

  var confidence = 0.58;
  if (candidates.isNotEmpty) {
    final signalCount = keyPoints.length +
        actionItems.length +
        schedules.length +
        sharedFiles.length;
    final ratio = signalCount / math.max(1, ordered.length);
    confidence = (0.64 + math.min(0.22, ratio * 0.28) + (candidates.length >= 3 ? 0.07 : 0.0))
        .clamp(0.55, 0.96);
  }

  sw.stop();

  return ChatAiSummaryResult(
    conversationTitle: conversationTitle,
    analyzedCount: ordered.length,
    unreadCount: unreadCount,
    keyPoints: keyPoints,
    actionItems: actionItems,
    schedules: schedules,
    sharedFiles: sharedFiles.toList(),
    sharedImagesCount: sharedImagesCount,
    activeParticipants: participants.toList(),
    confidence: confidence,
    latencyMs: sw.elapsedMilliseconds,
    smartReplies: smartReplies,
  );
}

String _buildCandidateText(ChatMessageInput m) {
  final normalized = m.content.replaceAll(RegExp(r'\s+'), ' ').trim();
  final lower = normalized.toLowerCase();

  if (m.messageType == 'file' && m.fileName != null && m.fileName!.isNotEmpty) {
    if (normalized.isEmpty || lower == 'đã chia sẻ tài liệu.') {
      return 'Đã chia sẻ tài liệu ${m.fileName}';
    }
    return '$normalized (Tài liệu: ${m.fileName})';
  }

  if (normalized.isEmpty) return '';
  if (_chitchatOnly.contains(lower)) return '';
  if (normalized.length <= 3 && !RegExp(r'\d').hasMatch(normalized)) return '';

  return normalized;
}

List<String> _tokenize(String text) {
  final matches = _tokenRegex.allMatches(text.toLowerCase());
  final tokens = <String>[];
  for (final match in matches) {
    final token = match.group(0)!;
    if (token.length <= 1 && !RegExp(r'\d').hasMatch(token)) continue;
    if (_viStopWords.contains(token)) continue;
    tokens.add(token);
  }
  return tokens;
}

List<Map<String, double>> _buildTfIdfVectors(List<_CandidateDoc> docs) {
  final n = docs.length;
  final df = <String, int>{};

  for (final doc in docs) {
    for (final token in doc.tokens.toSet()) {
      df[token] = (df[token] ?? 0) + 1;
    }
  }

  final vectors = <Map<String, double>>[];
  for (final doc in docs) {
    final tf = <String, int>{};
    for (final token in doc.tokens) {
      tf[token] = (tf[token] ?? 0) + 1;
    }
    final total = math.max(1, doc.tokens.length);
    final vec = <String, double>{};
    for (final entry in tf.entries) {
      final idf = math.log((n + 1) / ((df[entry.key] ?? 1) + 1)) + 1.0;
      vec[entry.key] = (entry.value / total) * idf;
    }
    vectors.add(vec);
  }
  return vectors;
}

double _cosineSimilarity(Map<String, double> a, Map<String, double> b) {
  if (a.isEmpty || b.isEmpty) return 0.0;
  var dot = 0.0;
  var normA = 0.0;
  var normB = 0.0;

  for (final entry in a.entries) {
    normA += entry.value * entry.value;
    final other = b[entry.key];
    if (other != null) {
      dot += entry.value * other;
    }
  }
  for (final value in b.values) {
    normB += value * value;
  }
  final denom = math.sqrt(normA) * math.sqrt(normB);
  if (denom <= 0.000001) return 0.0;
  return dot / denom;
}

List<double> _scoreWithTextRank(List<_CandidateDoc> docs) {
  final n = docs.length;
  final vectors = _buildTfIdfVectors(docs);
  final priors = List<double>.filled(n, 1.0);

  for (var i = 0; i < n; i++) {
    final m = docs[i].message;
    final lower = docs[i].text.toLowerCase();
    var boost = 0.0;
    if (m.isPinned) boost += 1.4;
    if (m.fileName != null && m.fileName!.isNotEmpty) boost += 0.35;

    var kwHits = 0;
    for (final kw in _priorityKeywords) {
      if (lower.contains(kw)) kwHits++;
    }
    boost += math.min(1.6, kwHits * 0.4);

    if (_timeRegex.hasMatch(lower) || _dateRegex.hasMatch(lower)) {
      boost += 0.45;
    }
    priors[i] = 1.0 + boost;
  }

  if (n == 1) return priors;

  final weights = List.generate(n, (_) => List<double>.filled(n, 0.0));
  final outSum = List<double>.filled(n, 0.0);

  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      final sim = _cosineSimilarity(vectors[i], vectors[j]) + 0.05;
      weights[i][j] = sim;
      weights[j][i] = sim;
      outSum[i] += sim;
      outSum[j] += sim;
    }
  }

  var ranks = List<double>.from(priors);
  const damping = 0.85;
  for (var iter = 0; iter < 12; iter++) {
    final next = List<double>.filled(n, 0.0);
    for (var i = 0; i < n; i++) {
      var rankSum = 0.0;
      for (var j = 0; j < n; j++) {
        if (i == j || outSum[j] <= 0) continue;
        rankSum += (weights[j][i] / outSum[j]) * ranks[j];
      }
      next[i] = (1 - damping) * priors[i] + damping * rankSum;
    }
    ranks = next;
  }

  for (var i = 0; i < n; i++) {
    ranks[i] = ranks[i] * 0.65 + priors[i] * 0.35;
  }
  return ranks;
}

List<String> _extractActionItems(List<ChatMessageInput> ordered) {
  final actions = <String>[];
  final seen = <String>{};

  for (final m in ordered) {
    if (m.messageType == 'system') continue;
    final text = m.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty || _chitchatOnly.contains(text.toLowerCase())) continue;

    final sentences = text.split(RegExp(r'[.!?\n]+'));
    for (final raw in sentences) {
      final s = raw.trim();
      if (s.length < 8) continue;
      final lower = s.toLowerCase();
      if (!_hasActionOrDecisionCue(lower)) continue;
      final normalizedKey = lower.replaceAll(RegExp(r'\s+'), ' ');
      if (seen.add(normalizedKey)) {
        final sender = m.senderName.trim();
        final entry = sender.isEmpty ? s : '$sender: ${_truncate(s, 110)}';
        actions.add(entry);
        if (actions.length >= 4) return actions;
      }
    }
  }
  return actions;
}

List<ExtractedChatSchedule> _extractSchedules(
  List<ChatMessageInput> ordered,
  DateTime referenceNow,
) {
  final results = <ExtractedChatSchedule>[];
  final seenKeys = <String>{};

  for (final m in ordered) {
    if (m.messageType == 'system') continue;
    final text = m.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) continue;
    final lower = text.toLowerCase();

    final timeMatch = _timeRegex.firstMatch(lower);
    final dateMatch = _dateRegex.firstMatch(lower);
    final relWeekday = _parseVietnameseWeekday(lower);
    final relDayOffset = _parseRelativeDayOffset(lower);

    final hasExplicitTime = timeMatch != null;
    final hasExplicitDate =
        dateMatch != null || relWeekday != null || relDayOffset != null;

    if (!hasExplicitTime && !hasExplicitDate) continue;
    if (!hasExplicitTime && !_hasScheduleCue(lower) && dateMatch == null) {
      continue;
    }

    var hour = 9;
    var minute = 0;
    if (timeMatch != null) {
      final parsedHour = int.tryParse(timeMatch.group(1) ?? '');
      final parsedMin = int.tryParse(timeMatch.group(2) ?? '0') ?? 0;
      if (parsedHour != null &&
          parsedHour >= 0 &&
          parsedHour <= 23 &&
          parsedMin >= 0 &&
          parsedMin <= 59) {
        hour = parsedHour;
        minute = parsedMin;
      }
    }

    var date = DateTime(referenceNow.year, referenceNow.month, referenceNow.day);
    if (dateMatch != null) {
      final d = int.tryParse(dateMatch.group(1) ?? '');
      final mo = int.tryParse(dateMatch.group(2) ?? '');
      final yRaw = dateMatch.group(3);
      var year = referenceNow.year;
      if (yRaw != null && yRaw.isNotEmpty) {
        final parsedY = int.tryParse(yRaw);
        if (parsedY != null) {
          year = parsedY < 100 ? 2000 + parsedY : parsedY;
        }
      }
      if (d != null && mo != null && d >= 1 && d <= 31 && mo >= 1 && mo <= 12) {
        date = DateTime(year, mo, d);
      }
    } else if (relDayOffset != null) {
      date = date.add(Duration(days: relDayOffset));
    } else if (relWeekday != null) {
      var diff = (relWeekday - date.weekday + 7) % 7;
      if (diff == 0 &&
          DateTime(date.year, date.month, date.day, hour, minute)
              .isBefore(referenceNow)) {
        diff = 7;
      }
      if (lower.contains('tuần sau') && diff < 7) {
        diff += 7;
      }
      date = date.add(Duration(days: diff));
    } else if (hasExplicitTime) {
      final candidateToday = DateTime(
        date.year,
        date.month,
        date.day,
        hour,
        minute,
      );
      if (candidateToday.isBefore(referenceNow)) {
        date = date.add(const Duration(days: 1));
      }
    }

    final suggestedStart = DateTime(
      date.year,
      date.month,
      date.day,
      hour,
      minute,
    );
    final hh = hour.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    final dd = suggestedStart.day.toString().padLeft(2, '0');
    final mo = suggestedStart.month.toString().padLeft(2, '0');
    final timeLabel = '$hh:$mm · $dd/$mo/${suggestedStart.year}';

    final title = _deriveScheduleTitle(text);
    final dedupKey = '${suggestedStart.toIso8601String()}:$title';
    if (seenKeys.add(dedupKey)) {
      results.add(
        ExtractedChatSchedule(
          title: title,
          timeLabel: timeLabel,
          suggestedStart: suggestedStart,
          sourceSender: m.senderName.trim().isEmpty
              ? 'Thành viên'
              : m.senderName.trim(),
          sourceExcerpt: _truncate(text, 90),
        ),
      );
      if (results.length >= 3) break;
    }
  }

  return results;
}

int? _parseRelativeDayOffset(String lower) {
  if (lower.contains('hôm nay')) return 0;
  if (lower.contains('ngày mai') || RegExp(r'\bmai\b').hasMatch(lower)) {
    return 1;
  }
  if (lower.contains('ngày kia') || RegExp(r'\bmốt\b').hasMatch(lower)) {
    return 2;
  }
  return null;
}

int? _parseVietnameseWeekday(String lower) {
  if (lower.contains('chủ nhật') || RegExp(r'\bcn\b').hasMatch(lower)) {
    return DateTime.sunday;
  }
  if (lower.contains('thứ 2') || lower.contains('thứ hai')) {
    return DateTime.monday;
  }
  if (lower.contains('thứ 3') || lower.contains('thứ ba')) {
    return DateTime.tuesday;
  }
  if (lower.contains('thứ 4') || lower.contains('thứ tư')) {
    return DateTime.wednesday;
  }
  if (lower.contains('thứ 5') || lower.contains('thứ năm')) {
    return DateTime.thursday;
  }
  if (lower.contains('thứ 6') || lower.contains('thứ sáu')) {
    return DateTime.friday;
  }
  if (lower.contains('thứ 7') || lower.contains('thứ bảy')) {
    return DateTime.saturday;
  }
  return null;
}

String _deriveScheduleTitle(String text) {
  final lower = text.toLowerCase();
  if (lower.contains('nộp') || lower.contains('deadline') || lower.contains('hạn')) {
    return _truncate('Deadline: $text', 48);
  }
  if (lower.contains('họp') || lower.contains('gặp')) {
    return _truncate('Họp nhóm: $text', 48);
  }
  if (lower.contains('thi') || lower.contains('kiểm tra')) {
    return _truncate('Lịch thi / Kiểm tra: $text', 48);
  }
  return _truncate(text, 48);
}

bool _hasScheduleCue(String lower) {
  return lower.contains('họp') ||
      lower.contains('gặp') ||
      lower.contains('deadline') ||
      lower.contains('nộp') ||
      lower.contains('hạn') ||
      lower.contains('lịch') ||
      lower.contains('ngày mai') ||
      lower.contains('hôm nay') ||
      lower.contains('thứ ') ||
      lower.contains('chủ nhật') ||
      _timeRegex.hasMatch(lower);
}

bool _hasActionOrDecisionCue(String lower) {
  for (final kw in _actionKeywords) {
    if (lower.contains(kw)) return true;
  }
  return false;
}

String _truncate(String value, int maxLen) {
  if (value.length <= maxLen) return value;
  return '${value.substring(0, maxLen - 1).trimRight()}…';
}

class _CandidateDoc {
  final int index;
  final ChatMessageInput message;
  final String text;
  final List<String> tokens;

  const _CandidateDoc({
    required this.index,
    required this.message,
    required this.text,
    required this.tokens,
  });
}
