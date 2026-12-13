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
  final String summaryParagraph;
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
    required this.summaryParagraph,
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
    if (schedules.isEmpty) return summaryParagraph;
    final buf = StringBuffer(summaryParagraph)..writeln('\n');
    for (final s in schedules) {
      buf.writeln('• ${s.title} (${s.timeLabel})');
    }
    return buf.toString().trim();
  }
}

/// Engine NLP On-Device chạy 100% Offline trên Background Isolate.
/// Kết hợp TF-IDF + Cosine Similarity + TextRank + tổng hợp câu tiếng Việt tự nhiên.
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
      summaryParagraph: computed.summaryParagraph,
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
  'ông',
  'ê',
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
  'cà phê',
  'trao đổi',
  'quán',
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
  r'(?:^|\s|lúc|trước|vào|từ|tầm|khoảng|đến|tới)\s*(\d{1,2})\s*(?:(:|h|giờ)\s*(\d{2})?|(rưỡi))(?=\s|$|[,.!?])',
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

  final candidates = _buildSentenceCandidates(ordered);

  final pickedDocs = <_CandidateDoc>[];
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
      pickedDocs.add(doc);
      final sender = _shortDisplayName(doc.message.senderName);
      final text = _truncate(doc.text, 145);
      keyPoints.add('$sender: $text');
    }
  }

  final actionItems = _extractActionItems(ordered);
  final schedules = _extractSchedules(ordered, referenceNow);
  final summaryParagraph = _synthesizeSummaryParagraph(
    conversationTitle: conversationTitle,
    ordered: ordered,
    pickedDocs: pickedDocs,
    schedules: schedules,
    sharedFiles: sharedFiles.toList(),
    sharedImagesCount: sharedImagesCount,
    referenceNow: referenceNow,
  );
  final smartReplies = ChatAiSummarizer.generateSmartReplies(ordered);

  var confidence = 0.58;
  if (candidates.isNotEmpty) {
    final signalCount = keyPoints.length +
        actionItems.length +
        schedules.length +
        sharedFiles.length;
    final ratio = signalCount / math.max(1, ordered.length);
    confidence =
        (0.64 + math.min(0.22, ratio * 0.28) + (candidates.length >= 3 ? 0.07 : 0.0))
            .clamp(0.55, 0.96);
  }

  sw.stop();

  return ChatAiSummaryResult(
    conversationTitle: conversationTitle,
    analyzedCount: ordered.length,
    unreadCount: unreadCount,
    summaryParagraph: summaryParagraph,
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

String _shortDisplayName(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return 'Thành viên';
  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length <= 2) return trimmed;
  return parts.last;
}

String _synthesizeSummaryParagraph({
  required String conversationTitle,
  required List<ChatMessageInput> ordered,
  required List<_CandidateDoc> pickedDocs,
  required List<ExtractedChatSchedule> schedules,
  required List<String> sharedFiles,
  required int sharedImagesCount,
  required DateTime referenceNow,
}) {
  if (ordered.isEmpty ||
      (pickedDocs.isEmpty && sharedFiles.isEmpty && sharedImagesCount == 0)) {
    return 'Chưa có nội dung nổi bật trong đoạn hội thoại này.';
  }

  final participants = <String>[];
  for (final m in ordered) {
    final name = _shortDisplayName(m.senderName);
    if (name.isNotEmpty && !participants.contains(name)) {
      participants.add(name);
    }
  }

  final allLower = ordered.map((m) => m.content.toLowerCase()).join(' ');
  final location = _extractLocation(ordered);
  final timePhrase = _formatNaturalTimePhrase(schedules, ordered, referenceNow);

  // Mẫu 1: Kế hoạch đi chơi / du lịch / cắm trại
  final tripSummary = _trySynthesizeTripSummary(
    ordered: ordered,
    participants: participants,
    allLower: allLower,
    sharedFiles: sharedFiles,
    sharedImagesCount: sharedImagesCount,
  );
  if (tripSummary != null) return tripSummary;

  // Mẫu 2: Rủ hẹn cà phê / ăn uống
  final socialSummary = _trySynthesizeSocialMeetup(
    participants: participants,
    allLower: allLower,
    timePhrase: timePhrase,
    location: location,
  );
  if (socialSummary != null) return socialSummary;

  // Mẫu 3: Học tập / Đồ án / Hội thoại bất kỳ (TextRank cấp câu)
  return _synthesizeGeneralSummary(
    conversationTitle: conversationTitle,
    participants: participants,
    pickedDocs: pickedDocs,
    location: location,
    sharedFiles: sharedFiles,
    sharedImagesCount: sharedImagesCount,
  );
}

String? _trySynthesizeTripSummary({
  required List<ChatMessageInput> ordered,
  required List<String> participants,
  required String allLower,
  required List<String> sharedFiles,
  required int sharedImagesCount,
}) {
  final isTrip = (allLower.contains('đi chơi') ||
          allLower.contains('đổi gió') ||
          allLower.contains('du lịch') ||
          allLower.contains('cắm trại') ||
          allLower.contains('săn mây') ||
          allLower.contains('phượt') ||
          allLower.contains('dã ngoại') ||
          allLower.contains('2 ngày 1 đêm')) &&
      !(allLower.contains('nộp bài') ||
          allLower.contains('báo cáo') ||
          allLower.contains('deadline'));
  if (!isTrip) return null;

  final initiator =
      participants.isNotEmpty ? participants.first : 'Một thành viên';
  final target = participants.length == 2
      ? participants[1]
      : (participants.length > 2 ? 'cả nhóm' : 'bạn');
  final partner = participants.length >= 2 ? participants[1] : 'bạn';

  final timeParts = <String>[];
  if (allLower.contains('cuối tuần')) timeParts.add('cuối tuần này');
  if (allLower.contains('2 ngày 1 đêm')) timeParts.add('2 ngày 1 đêm');
  if (allLower.contains('sáng thứ 7') || allLower.contains('sáng thứ bảy')) {
    if (allLower.contains('chiều chủ nhật')) {
      timeParts.add('từ sáng thứ 7 tới chiều Chủ nhật');
    } else {
      timeParts.add('từ sáng thứ 7');
    }
  }

  final activities = <String>[];
  if (allLower.contains('đà lạt')) {
    activities.add(
      allLower.contains('xe máy')
          ? 'chạy xe máy lên Đà Lạt'
          : 'đi Đà Lạt',
    );
  }
  if (allLower.contains('cắm trại')) {
    activities.add(
      allLower.contains('săn mây') ? 'cắm trại săn mây' : 'cắm trại',
    );
  } else if (activities.isEmpty) {
    activities.add('đi chơi đổi gió');
  }
  if (allLower.contains('nướng đồ ăn')) {
    activities.add('nướng đồ ăn');
  }

  final sentence1 = StringBuffer('$initiator rủ $target');
  if (timeParts.isNotEmpty) {
    sentence1.write(' ${timeParts.join(', ')}');
  }
  final activitiesText = activities.length <= 1
      ? activities.join('')
      : (activities.length == 2
          ? '${activities[0]} và ${activities[1]}'
          : '${activities.sublist(0, activities.length - 1).join(', ')} và ${activities.last}');
  sentence1.write(' $activitiesText.');

  // Trích xuất phân công chuẩn bị & hẹn bàn lịch trình
  final prepNotes = <String>[];
  for (final m in ordered) {
    final sender = _shortDisplayName(m.senderName);
    final assignee =
        sender == initiator ? partner : (participants.length == 2 ? initiator : 'mọi người');
    final text = m.content.replaceAll(RegExp(r'\s+'), ' ').trim();

    final hasMatch = RegExp(
      r'có\s+sẵn\s+(?:cái\s+|chiếc\s+)?([^,.!?\n]+?)(?:\s+rồi|\s*$|[,.!?])',
      caseSensitive: false,
    ).firstMatch(text);
    if (hasMatch != null) {
      final item = (hasMatch.group(1) ?? '').trim();
      if (item.isNotEmpty) {
        prepNotes.add('$sender chuẩn bị sẵn $item');
      }
    }

    final handleMatch = RegExp(
      r'lo\s+(?:phần\s+)?([^,.!?\n]+?)(?:\s+là được|\s*$|[,.!?])',
      caseSensitive: false,
    ).firstMatch(text);
    if (handleMatch != null) {
      final item = (handleMatch.group(1) ?? '').trim();
      if (item.isNotEmpty) {
        prepNotes.add('$assignee lo phần $item');
      }
    }
  }

  final hasPlanMeeting =
      allLower.contains('bàn kỹ lịch trình') ||
          allLower.contains('chia tiền') ||
          allLower.contains('lịch trình');
  if (hasPlanMeeting) {
    final who = participants.length == 2 ? 'cả hai' : 'cả nhóm';
    final timeNote = allLower.contains('tối nay') ? 'tối nay ' : '';
    final topic = allLower.contains('chia tiền')
        ? 'bàn kỹ lịch trình và chia tiền mua đồ ăn'
        : 'bàn kỹ lịch trình';
    prepNotes.add('$timeNote$who hẹn gặp $topic');
  }

  final buf = StringBuffer(sentence1.toString());
  if (prepNotes.isNotEmpty) {
    buf.write(' ${_capitalizeFirst(prepNotes.join(', '))}.');
  }
  if (sharedFiles.isNotEmpty || sharedImagesCount > 0) {
    final extras = <String>[];
    if (sharedFiles.isNotEmpty) extras.add('tài liệu ${sharedFiles.join(', ')}');
    if (sharedImagesCount > 0) extras.add('$sharedImagesCount ảnh');
    buf.write(' Có chia sẻ thêm ${extras.join(' và ')}.');
  }
  return buf.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

String? _trySynthesizeSocialMeetup({
  required List<String> participants,
  required String allLower,
  required String? timePhrase,
  required String? location,
}) {
  final hasCoffeeOrSocial = (allLower.contains('cà phê') ||
          allLower.contains('cafe') ||
          allLower.contains('cf') ||
          allLower.contains('trà sữa') ||
          allLower.contains('chém gió') ||
          allLower.contains('làm ly')) &&
      !(allLower.contains('báo cáo') ||
          allLower.contains('deadline') ||
          allLower.contains('nộp bài') ||
          allLower.contains('cắm trại'));
  if (!hasCoffeeOrSocial) return null;

  final initiator =
      participants.isNotEmpty ? participants.first : 'Một thành viên';
  final target = participants.length == 2
      ? participants[1]
      : (participants.length > 2 ? 'mọi người' : 'bạn');
  final hasDiscussionReason = allLower.contains('có chuyện') ||
      allLower.contains('hỏi ý kiến') ||
      allLower.contains('trao đổi') ||
      allLower.contains('bàn');

  final buf = StringBuffer('$initiator rủ $target');
  if (timePhrase != null) {
    buf.write(' $timePhrase');
  }
  if (hasDiscussionReason) {
    buf.write(' đi cà phê vì có chuyện cần trao đổi');
  } else {
    buf.write(' đi cà phê trò chuyện');
  }
  if (location != null) {
    buf.write(', địa điểm tại $location');
  }
  buf.write('.');
  return buf.toString();
}

String _synthesizeGeneralSummary({
  required String conversationTitle,
  required List<String> participants,
  required List<_CandidateDoc> pickedDocs,
  required String? location,
  required List<String> sharedFiles,
  required int sharedImagesCount,
}) {
  final sentences = <String>[];
  for (final doc in pickedDocs) {
    final sender = _shortDisplayName(doc.message.senderName);
    final rewritten = _rewriteSentenceCleanly(doc.text, sender, participants);
    if (rewritten.isEmpty) continue;
    final duplicate = sentences.any(
      (s) => s.toLowerCase() == rewritten.toLowerCase(),
    );
    if (!duplicate) {
      sentences.add(rewritten);
    }
    if (sentences.length >= 3) break;
  }

  final out = StringBuffer();
  if (sentences.isNotEmpty) {
    out.write(sentences.map((s) => '$s.').join(' '));
  } else {
    final who =
        participants.isEmpty ? 'Các thành viên' : participants.join(', ');
    out.write('$who đã trao đổi nhanh trong $conversationTitle.');
  }

  if (location != null &&
      !out.toString().toLowerCase().contains(location.toLowerCase())) {
    out.write(' Địa điểm tại $location.');
  }

  if (sharedFiles.isNotEmpty || sharedImagesCount > 0) {
    final extras = <String>[];
    if (sharedFiles.isNotEmpty) {
      extras.add('tài liệu ${sharedFiles.join(', ')}');
    }
    if (sharedImagesCount > 0) {
      extras.add('$sharedImagesCount ảnh');
    }
    out.write(' Ngoài ra có chia sẻ ${extras.join(' và ')}.');
  }

  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

List<_CandidateDoc> _buildSentenceCandidates(List<ChatMessageInput> ordered) {
  final candidates = <_CandidateDoc>[];
  var runningIndex = 0;

  for (final m in ordered) {
    if (m.messageType == 'system') continue;
    final whole = _buildCandidateText(m);
    if (whole.isEmpty) continue;

    final rawParts = whole.split(RegExp(r'(?:[.!?]+(?:\s+|$)|\n+)'));
    for (final raw in rawParts) {
      final cleaned = _cleanSingleSentence(raw);
      if (cleaned.isEmpty || _isExclamationOrFiller(cleaned)) continue;
      final tokens = _tokenize(cleaned);
      if (tokens.isEmpty && m.fileName == null) continue;
      candidates.add(
        _CandidateDoc(
          index: runningIndex++,
          message: m,
          text: cleaned,
          tokens: tokens,
        ),
      );
    }
  }
  return candidates;
}

String _cleanSingleSentence(String raw) {
  var text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  // Loại bỏ cụm chào/gọi đầu câu dài trước (ê ku, ê ông, mọi người ơi, vậy thì...)
  text = text.replaceFirst(
    RegExp(
      r'^(?:ê\s+(?:ku|cu|ông|bà|bạn|cậu|mày|bro|em|anh|chị|ad)|ê|alo|chào|hi|hello|mọi người ơi|cả nhóm ơi|vậy thì|thế thì|nghe này|này)[,!?\s]*',
      caseSensitive: false,
    ),
    '',
  );
  // Loại bỏ tiểu từ cuối câu
  text = text.replaceFirst(
    RegExp(
      r'[\s,]*(?:nhé|nha|nè|ạ|á|à|ha|hả|vậy|đó|chứ|luôn á|luôn nha)[!?.]*$',
      caseSensitive: false,
    ),
    '',
  );
  return text.replaceAll(RegExp(r'[.!?]+$'), '').trim();
}

bool _isExclamationOrFiller(String cleaned) {
  final lower = cleaned.toLowerCase();
  if (_chitchatOnly.contains(lower)) return true;
  if (lower.length < 10 && !RegExp(r'\d').hasMatch(lower)) return true;

  const fillerPhrases = [
    'triển liền',
    'nghe cuốn',
    'hết bài',
    'chán muốn chết',
    'stress ngang',
    'ngồi lì ở nhà',
    'chill lắm',
    'khoảng mấy giờ',
  ];
  var matchedFiller = false;
  for (final phrase in fillerPhrases) {
    if (lower.contains(phrase)) {
      matchedFiller = true;
      break;
    }
  }
  if (matchedFiller &&
      !lower.contains('đà lạt') &&
      !lower.contains('cắm trại') &&
      !lower.contains('nướng đồ ăn') &&
      !lower.contains('họp') &&
      !lower.contains('nộp') &&
      !lower.contains('deadline')) {
    return true;
  }
  return false;
}

String _rewriteSentenceCleanly(
  String raw,
  String sender,
  List<String> participants,
) {
  var text = _cleanSingleSentence(raw);
  if (text.isEmpty) return '';

  final isProposal = RegExp(r'^(?:hay là|hay)\s+', caseSensitive: false)
      .hasMatch(text);
  if (isProposal) {
    text = text.replaceFirst(
      RegExp(r'^(?:hay là|hay)\s+', caseSensitive: false),
      '',
    );
  }

  // Đổi ngôi thứ 1 -> tên người gửi (hoặc 'cả nhóm' nếu dạng đề xuất chung)
  text = text.replaceAllMapped(
    RegExp(r'\b(mình|tui|tớ)\b', caseSensitive: false),
    (_) => sender,
  );

  // Nếu hội thoại 2 người, đổi 'ông/cậu' thành tên người còn lại
  if (participants.length == 2) {
    final other = participants.firstWhere(
      (p) => p != sender,
      orElse: () => '',
    );
    if (other.isNotEmpty) {
      text = text.replaceAllMapped(
        RegExp(r'\b(ông|cậu)\b', caseSensitive: false),
        (_) => other,
      );
    }
  }

  text = text.replaceAllMapped(
    RegExp(r'\b(cả nhóm|mọi người|tụi mình)\b', caseSensitive: false),
    (m) => m.group(0)!.toLowerCase(),
  );

  if (isProposal) {
    final withoutLeadingSender = text.replaceFirst(
      RegExp('^${RegExp.escape(sender)}\\s+', caseSensitive: false),
      '',
    );
    return '$sender đề xuất ${_lowercaseFirst(withoutLeadingSender)}';
  }

  final hasSenderAlready = RegExp(
    '^${RegExp.escape(sender)}\\b',
    caseSensitive: false,
  ).hasMatch(text);
  final startsWithGroupSubject = RegExp(
    r'^(?:cả nhóm|mọi người|tụi mình|hai bạn)\b',
    caseSensitive: false,
  ).hasMatch(text);
  final containsSenderInClause = RegExp(
    '\\b${RegExp.escape(sender)}\\b',
    caseSensitive: false,
  ).hasMatch(text);

  if (hasSenderAlready || startsWithGroupSubject || containsSenderInClause) {
    return _capitalizeFirst(text);
  }
  return '$sender ${_lowercaseFirst(text)}';
}

String? _extractLocation(List<ChatMessageInput> ordered) {
  final patterns = [
    RegExp(
      r'(?:địa điểm\s*(?:tại|ở)?|tại|ở)\s+([^,.!?\n]+)',
      caseSensitive: false,
    ),
    RegExp(
      r'\b(quán\s+[^,.!?\n]+)',
      caseSensitive: false,
    ),
    RegExp(
      r'\b(thư viện[^,.!?\n]*|phòng\s+[A-Z0-9]+|căn tin[^,.!?\n]*)',
      caseSensitive: false,
    ),
  ];

  String? best;
  for (final m in ordered) {
    final text = m.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) continue;
    for (final p in patterns) {
      final match = p.firstMatch(text);
      if (match != null) {
        var candidate = (match.group(1) ?? '').trim();
        candidate = candidate.replaceFirst(
          RegExp(r'\s+(?:để|cho|lúc|vào|tầm|khoảng)\b.*$', caseSensitive: false),
          '',
        );
        candidate = candidate.replaceFirst(
          RegExp(r'[\s,]*(?:nhé|nha|nè|ạ|á|chứ)[!?.]*$', caseSensitive: false),
          '',
        );
        candidate = candidate.replaceAll(RegExp(r'[.!?,]+$'), '').trim();
        final candLower = candidate.toLowerCase();
        if (candLower.contains('riết') ||
            candLower.contains('stress') ||
            candLower.contains('nhà') && candLower.split(' ').length <= 3) {
          continue;
        }
        if (candidate.length >= 4 && candidate.length <= 55) {
          best = candidate;
        }
      }
    }
  }
  return best;
}

String? _formatNaturalTimePhrase(
  List<ExtractedChatSchedule> schedules,
  List<ChatMessageInput> ordered,
  DateTime referenceNow,
) {
  if (schedules.isEmpty) return null;
  final s = schedules.last;
  final dt = s.suggestedStart;
  final sameDay = dt.year == referenceNow.year &&
      dt.month == referenceNow.month &&
      dt.day == referenceNow.day;

  final hour12 = dt.hour > 12 ? dt.hour - 12 : dt.hour;
  final minPart = dt.minute == 0
      ? 'giờ'
      : (dt.minute == 30 ? 'rưỡi' : ':${dt.minute.toString().padLeft(2, '0')}');

  final timeStr = dt.hour >= 18
      ? 'tối${sameDay ? ' nay' : ''} $hour12 $minPart'.replaceAll(' :', ':')
      : (dt.hour >= 13
          ? 'chiều${sameDay ? ' nay' : ''} $hour12 $minPart'.replaceAll(' :', ':')
          : 'lúc ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}');

  if (sameDay) return timeStr;
  final dd = dt.day.toString().padLeft(2, '0');
  final mo = dt.month.toString().padLeft(2, '0');
  return '$timeStr ngày $dd/$mo';
}

String _capitalizeFirst(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}

String _lowercaseFirst(String s) {
  if (s.isEmpty) return s;
  return s[0].toLowerCase() + s.substring(1);
}

String _buildCandidateText(ChatMessageInput m) {
  final normalized = m.content.replaceAll(RegExp(r'\s+'), ' ').trim();
  final lower = normalized.toLowerCase();

  if (m.messageType == 'file' && m.fileName != null && m.fileName!.isNotEmpty) {
    if (normalized.isEmpty || lower == 'đã chia sẻ tài liệu.') {
      return 'Đã chia sẻ tài liệu ${m.fileName}';
    }
    return '${normalized.replaceAll(RegExp(r'[.!?]+$'), '')} — tài liệu ${m.fileName}';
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
        final sender = _shortDisplayName(m.senderName);
        final entry = '$sender: ${_truncate(s, 110)}';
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
  final byGroup = <String, ExtractedChatSchedule>{};

  final allLower = ordered.map((m) => m.content.toLowerCase()).join(' ');
  final conversationEvening = allLower.contains('tối');
  final conversationAfternoon = allLower.contains('chiều');
  final conversationToday =
      allLower.contains('hôm nay') || allLower.contains('tối nay');
  final location = _extractLocation(ordered);

  for (final m in ordered) {
    if (m.messageType == 'system') continue;
    final text = m.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) continue;
    final lower = text.toLowerCase();

    // Bỏ qua câu nêu lý do bận cá nhân (ví dụ: "ăn cơm với gia đình... mới xong")
    final isPersonalBusyNote =
        (lower.contains('mới xong') ||
                lower.contains('đang bận') ||
                lower.contains('ăn cơm')) &&
            !lower.contains('họp') &&
            !lower.contains('nộp') &&
            !lower.contains('cũng được');
    if (isPersonalBusyNote) continue;

    final timeMatch = _timeRegex.firstMatch(lower);
    final dateMatch = _dateRegex.firstMatch(lower);
    final relWeekday = _parseVietnameseWeekday(lower);
    final relDayOffset = _parseRelativeDayOffset(lower) ??
        (conversationToday &&
                timeMatch != null &&
                dateMatch == null &&
                relWeekday == null
            ? 0
            : null);

    final hasExplicitTime = timeMatch != null;
    // Chỉ chấp nhận tạo lịch khi có giờ cụ thể hoặc ngày lịch cụ thể (tránh lịch giả 09:00)
    if (!hasExplicitTime && dateMatch == null) continue;
    if (!hasExplicitTime && !_hasScheduleCue(lower)) continue;

    var hour = 9;
    var minute = 0;
    if (timeMatch != null) {
      final parsedHour = int.tryParse(timeMatch.group(1) ?? '');
      final isRuoi = timeMatch.group(4) != null;
      final parsedMin =
          isRuoi ? 30 : (int.tryParse(timeMatch.group(3) ?? '0') ?? 0);
      if (parsedHour != null &&
          parsedHour >= 0 &&
          parsedHour <= 23 &&
          parsedMin >= 0 &&
          parsedMin <= 59) {
        hour = parsedHour;
        minute = parsedMin;
        final isEveningCtx = lower.contains('tối') ||
            (conversationEvening && !lower.contains('sáng'));
        final isAfternoonCtx = lower.contains('chiều') ||
            (conversationAfternoon && !lower.contains('sáng'));
        if (hour >= 1 && hour <= 11 && !lower.contains('sáng')) {
          if (isEveningCtx && hour >= 6) {
            hour += 12;
          } else if (isAfternoonCtx && hour <= 6) {
            hour += 12;
          }
        }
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
      if (candidateToday.isBefore(referenceNow) && !conversationToday) {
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

    final category = _detectEventCategory(lower, allLower);
    final title = _deriveScheduleTitle(text, category, location);
    final groupKey =
        '${suggestedStart.year}-${suggestedStart.month}-${suggestedStart.day}:$category';

    // Nếu cùng loại sự kiện trong cùng ngày, giữ bản chốt mới nhất
    byGroup[groupKey] = ExtractedChatSchedule(
      title: title,
      timeLabel: timeLabel,
      suggestedStart: suggestedStart,
      sourceSender: _shortDisplayName(m.senderName),
      sourceExcerpt: _truncate(text, 90),
    );
  }

  return byGroup.values.take(3).toList();
}

int? _parseRelativeDayOffset(String lower) {
  if (lower.contains('hôm nay') || lower.contains('tối nay')) return 0;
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

String _detectEventCategory(String lower, String conversationLower) {
  if (lower.contains('nộp') || lower.contains('deadline') || lower.contains('hạn')) {
    return 'deadline';
  }
  if (lower.contains('thi') || lower.contains('kiểm tra')) {
    return 'exam';
  }
  if (lower.contains('họp') || lower.contains('gặp')) {
    return 'meeting';
  }
  if (conversationLower.contains('cà phê') ||
      conversationLower.contains('cafe') ||
      conversationLower.contains('cf') ||
      conversationLower.contains('trà sữa')) {
    return 'meetup';
  }
  return 'general';
}

String _deriveScheduleTitle(
  String text,
  String category,
  String? location,
) {
  if (category == 'meetup') {
    return location != null
        ? _truncate('Hẹn cà phê · $location', 48)
        : 'Hẹn cà phê';
  }
  if (category == 'meeting') {
    return location != null
        ? _truncate('Họp nhóm · $location', 48)
        : 'Họp nhóm';
  }
  final cleaned = text
      .replaceFirst(
        RegExp(r'^(?:cả nhóm|mọi người)\s*', caseSensitive: false),
        '',
      )
      .replaceFirst(
        RegExp(r'[\s,]*(?:nhé|nha|nè|ạ|á)[!?.]*$', caseSensitive: false),
        '',
      )
      .trim();
  if (category == 'deadline') {
    return _truncate('Deadline: $cleaned', 48);
  }
  if (category == 'exam') {
    return _truncate('Lịch thi / Kiểm tra: $cleaned', 48);
  }
  return _truncate(cleaned, 48);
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
      lower.contains('tối nay') ||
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
