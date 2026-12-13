import 'package:capgo/core/ai/chat_ai_summarizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('1. summarizeSync chọn ý chính quyết định/deadline thay vì câu tán gẫu', () {
    final now = DateTime(2026, 12, 12, 10, 0);
    final messages = [
      ChatMessageInput(
        id: '1',
        senderName: 'Duy',
        content: 'ok',
        createdAt: now.subtract(const Duration(minutes: 30)),
      ),
      ChatMessageInput(
        id: '2',
        senderName: 'Linh',
        content: 'haha',
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      ChatMessageInput(
        id: '3',
        senderName: 'HuannLee',
        content:
            'Cả nhóm chốt giao diện Paper & Coffee và nộp báo cáo trước 23:59 ngày 14/12 nhé.',
        isPinned: true,
        createdAt: now.subtract(const Duration(minutes: 20)),
      ),
      ChatMessageInput(
        id: '4',
        senderName: 'Quang Duy',
        content: 'Chiều thứ Sáu lúc 14:00 mình họp nhóm ở thư viện VKU để test app.',
        createdAt: now.subtract(const Duration(minutes: 10)),
      ),
      ChatMessageInput(
        id: '5',
        senderName: 'Minh Khoa',
        content: 'Mình gửi slide bảo vệ mới nhất nha.',
        messageType: 'file',
        fileName: 'BaoCao_CapGo_Final.pdf',
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
      ChatMessageInput(
        id: '6',
        senderName: 'Linh',
        content: 'Ảnh chụp bảng phân công',
        messageType: 'image',
        mediaCount: 2,
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
    ];

    final res = ChatAiSummarizer.summarizeSync(
      conversationTitle: 'Nhóm Cross-Platform VKU',
      messages: messages,
      unreadCount: 4,
      referenceNow: now,
    );

    expect(res.analyzedCount, 6);
    expect(res.unreadCount, 4);
    expect(res.keyPoints.join('\n'), isNot(contains(': ok')));
    expect(res.keyPoints.join('\n'), isNot(contains(': haha')));
    expect(res.keyPoints.any((k) => k.contains('Paper & Coffee') || k.contains('14/12')), isTrue);
    expect(res.actionItems, isNotEmpty);
    expect(res.schedules.length, greaterThanOrEqualTo(2));
    expect(res.schedules.first.suggestedStart.hour, 23);
    expect(res.schedules.first.suggestedStart.minute, 59);
    expect(res.schedules.first.suggestedStart.day, 14);
    expect(res.schedules.first.suggestedStart.month, 12);
    expect(res.sharedFiles, contains('BaoCao_CapGo_Final.pdf'));
    expect(res.sharedImagesCount, 2);
    expect(res.confidence, inInclusiveRange(0.55, 0.96));
    expect(res.latencyMs, greaterThanOrEqualTo(0));
    expect(res.engineLabel, contains('Isolate'));
    expect(res.summaryParagraph, isNotEmpty);
    expect(res.summaryParagraph, isNot(startsWith('HuannLee:')));
    expect(res.toFormattedSummaryText(), isNotEmpty);
  });

  test('2. summarizeAsync chạy thành công trên Background Isolate', () async {
    final now = DateTime(2026, 12, 12, 14, 0);
    final res = await ChatAiSummarizer.summarizeAsync(
      conversationTitle: 'Nhóm Đồ án',
      messages: [
        ChatMessageInput(
          id: 'a1',
          senderName: 'Tuấn',
          content: 'Ngày mai 08:30 họp nhóm kiểm tra phần On-Device AI nhé.',
          createdAt: now,
        ),
        ChatMessageInput(
          id: 'a2',
          senderName: 'An',
          content: 'Mình phụ trách viết unit test và benchmark latency.',
          createdAt: now.add(const Duration(minutes: 2)),
        ),
      ],
      unreadCount: 2,
      referenceNow: now,
    );

    expect(res.keyPoints, isNotEmpty);
    expect(res.schedules, isNotEmpty);
    expect(res.schedules.first.suggestedStart.day, 13);
    expect(res.schedules.first.suggestedStart.hour, 8);
    expect(res.schedules.first.suggestedStart.minute, 30);
    expect(res.latencyMs, greaterThanOrEqualTo(0));
  });

  test('3. generateSmartReplies trả về đúng 3 gợi ý theo ngữ cảnh & xử lý danh sách rỗng', () {
    final emptyRes = ChatAiSummarizer.summarizeSync(
      conversationTitle: 'Trống',
      messages: const [],
    );
    expect(emptyRes.keyPoints, isEmpty);
    expect(emptyRes.smartReplies, hasLength(3));

    final fileReplies = ChatAiSummarizer.generateSmartReplies([
      ChatMessageInput(
        id: 'f1',
        senderName: 'Duy',
        content: 'Đã chia sẻ tài liệu.',
        messageType: 'file',
        fileName: 'Slide.pdf',
        createdAt: DateTime(2026, 12, 12),
      ),
    ]);
    expect(fileReplies, hasLength(3));
    expect(fileReplies.any((r) => r.contains('file') || r.contains('tải')), isTrue);

    final scheduleReplies = ChatAiSummarizer.generateSmartReplies([
      ChatMessageInput(
        id: 's1',
        senderName: 'Linh',
        content: '15:00 chiều nay họp nhóm ở phòng A204 nhé?',
        createdAt: DateTime(2026, 12, 12),
      ),
    ]);
    expect(scheduleReplies, hasLength(3));
    expect(scheduleReplies.any((r) => r.contains('giờ') || r.contains('lịch')), isTrue);
  });

  test('4. Tổng hợp đoạn văn tóm tắt tự nhiên cho hội thoại rủ hẹn cà phê (Minh & Huy)', () {
    final now = DateTime(2026, 12, 12, 15, 0);
    final res = ChatAiSummarizer.summarizeSync(
      conversationTitle: 'Huy',
      referenceNow: now,
      messages: [
        ChatMessageInput(
          id: 'm1',
          senderName: 'Minh',
          content:
              'Ê ông, tối nay rảnh không? Đi làm ly cà phê đi, tui có chuyện này muốn hỏi ý kiến ông chút.',
          createdAt: now.subtract(const Duration(minutes: 6)),
        ),
        ChatMessageInput(
          id: 'm2',
          senderName: 'Huy',
          content:
              'Tối nay hả? Khoảng mấy giờ ông? Nay tui có hẹn ăn cơm với gia đình tầm 7 rưỡi, chắc phải 8 rưỡi hơn mới xong á.',
          createdAt: now.subtract(const Duration(minutes: 4)),
        ),
        ChatMessageInput(
          id: 'm3',
          senderName: 'Minh',
          content:
              'Tầm 9 giờ cũng được, ngồi chém gió tới 10 rưỡi rồi về. Quán cũ ngay ngã tư nhé?',
          createdAt: now.subtract(const Duration(minutes: 2)),
        ),
      ],
    );

    expect(res.summaryParagraph, contains('Minh'));
    expect(res.summaryParagraph, contains('Huy'));
    expect(res.summaryParagraph, contains('9 giờ'));
    expect(res.summaryParagraph, contains('trao đổi'));
    expect(res.summaryParagraph.toLowerCase(), contains('quán cũ ngay ngã tư'));
    expect(res.summaryParagraph, isNot(contains('Minh: Ê ông')));
    expect(res.schedules, hasLength(1));
    expect(res.schedules.first.suggestedStart.hour, 21);
    expect(res.schedules.first.suggestedStart.minute, 0);
    expect(res.schedules.first.title.toLowerCase(), contains('quán cũ ngay ngã tư'));
  });

  test('5. Tổng hợp tự nhiên cho hội thoại đi chơi / cắm trại Đà Lạt (Hoàng & Nam)', () {
    final now = DateTime(2026, 12, 12, 15, 45);
    final res = ChatAiSummarizer.summarizeSync(
      conversationTitle: 'Hoàng',
      referenceNow: now,
      messages: [
        ChatMessageInput(
          id: 't1',
          senderName: 'Hoàng',
          content:
              'Ê ku, cuối tuần này làm chuyến đi chơi đâu đổi gió không? Ngồi lì ở nhà riết stress ngang luôn á.',
          createdAt: now.subtract(const Duration(minutes: 10)),
        ),
        ChatMessageInput(
          id: 't2',
          senderName: 'Nam',
          content:
              'Triển liền ông ơi! Tui cũng đang chán muốn chết đây. Mà tính đi đâu gần gần thôi hay đi xa? Tui chỉ rảnh được từ sáng thứ 7 tới chiều Chủ nhật thôi đó.',
          createdAt: now.subtract(const Duration(minutes: 8)),
        ),
        ChatMessageInput(
          id: 't3',
          senderName: 'Hoàng',
          content:
              'Vậy thì đi tầm 2 ngày 1 đêm là đẹp nhất. Hay mình chạy xe máy lên Đà Lạt hoặc kiếm chỗ nào cắm trại săn mây đi, thời tiết mùa này đang se se lạnh chill lắm.',
          createdAt: now.subtract(const Duration(minutes: 6)),
        ),
        ChatMessageInput(
          id: 't4',
          senderName: 'Nam',
          content:
              'Nghe cuốn nha! Cắm trại cũng hay đó, đỡ tốn tiền khách sạn mà tối ngồi nướng đồ ăn tâm sự thì hết bài. Ông có lều trại gì chưa hay ra tiệm thuê?',
          createdAt: now.subtract(const Duration(minutes: 4)),
        ),
        ChatMessageInput(
          id: 't5',
          senderName: 'Hoàng',
          content:
              'Tui có sẵn cái lều 2 người rồi, ông lo phần bếp nướng mini với mấy đồ lặt vặt là được. Tối nay rảnh qua nhà tui bàn kỹ lịch trình với chia tiền mua đồ ăn luôn nhé.',
          createdAt: now.subtract(const Duration(minutes: 2)),
        ),
      ],
    );

    expect(res.summaryParagraph, contains('Hoàng'));
    expect(res.summaryParagraph, contains('Nam'));
    expect(res.summaryParagraph, contains('cuối tuần'));
    expect(res.summaryParagraph, contains('Đà Lạt'));
    expect(res.summaryParagraph, contains('cắm trại'));
    expect(res.summaryParagraph, contains('lều 2 người'));
    expect(res.summaryParagraph, contains('bếp nướng mini'));
    expect(res.summaryParagraph, contains('lịch trình'));
    expect(res.summaryParagraph, isNot(contains('Hoàng ku')));
    expect(res.summaryParagraph, isNot(contains('Hoàng hay Hoàng')));
    expect(res.summaryParagraph.toLowerCase(), isNot(contains('nghe cuốn')));
    expect(res.summaryParagraph.toLowerCase(), isNot(contains('stress ngang')));
  });

  test('6. Tổng hợp hội thoại bất kỳ (đặt áo lớp / mượn đồ) không lặp tên người gửi', () {
    final now = DateTime(2026, 12, 12, 16, 0);
    final res = ChatAiSummarizer.summarizeSync(
      conversationTitle: 'Lớp 23GITB',
      referenceNow: now,
      messages: [
        ChatMessageInput(
          id: 'g1',
          senderName: 'An',
          content: 'Ê ku, hay mình chốt đặt áo lớp màu nâu kem nhé?',
          createdAt: now.subtract(const Duration(minutes: 5)),
        ),
        ChatMessageInput(
          id: 'g2',
          senderName: 'Bình',
          content: 'Mình thống nhất size M cho đa số và gửi danh sách trước 17:00 ngày mai.',
          createdAt: now.subtract(const Duration(minutes: 2)),
        ),
      ],
    );

    expect(res.summaryParagraph, isNotEmpty);
    expect(res.summaryParagraph, isNot(contains('An ku')));
    expect(res.summaryParagraph, isNot(contains('An hay An')));
    expect(res.summaryParagraph, contains('đề xuất'));
  });
}
