-- =============================================================================
-- CapGo Vietnamese Demo Seed Data (VKU Student Context)
-- Safe to run repeatedly in Supabase SQL Editor after schema.sql
-- =============================================================================

-- 1. Shared Campus, Community, Room & Quiz Catalog
INSERT INTO public.communities (id, name, category, description, rules, members_count, weekly_posts_count, requires_approval)
VALUES
  ('11111111-1111-4111-8111-111111111101', 'Thiết kế sáng tạo', 'academic', 'Cùng thực hành UI/UX, góp ý portfolio và chia sẻ ý tưởng.', 'Tôn trọng tác giả · Góp ý xây dựng · Không quảng cáo', 326, 18, TRUE),
  ('11111111-1111-4111-8111-111111111102', 'Cùng học Cơ sở dữ liệu', 'academic', 'Giải bài SQL, chia sẻ tài liệu và ôn thi cùng nhau.', 'Chia sẻ đề cương chuẩn · Hỗ trợ bạn học', 184, 12, FALSE),
  ('11111111-1111-4111-8111-111111111103', 'Trạm xanh sinh viên', 'hobby', 'Lan tỏa lối sống xanh, trao đổi đồ cũ và hoạt động tình nguyện tại VKU.', 'Tích cực · Bảo vệ môi trường học đường', 512, 9, FALSE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.campus_events (id, title, category, description, speaker, event_date, end_time, location, is_free, capacity, remaining_slots)
VALUES
  ('22222222-2222-4222-8222-222222222201', 'Workshop Flutter cơ bản', 'WORKSHOP · LẬP TRÌNH MOBILE', 'Khám phá Widget, State và cách xây dựng giao diện mobile mượt 60fps.', 'CLB Công nghệ VKU', NOW() + INTERVAL '3 days', '16:30', 'Hội trường A', TRUE, 120, 28),
  ('22222222-2222-4222-8222-222222222202', 'Ngày hội câu lạc bộ VKU', 'GIAO LƯU · 16 CÂU LẠC BỘ', 'Tìm hiểu các CLB học thuật, kỹ năng, tình nguyện và nhận quà chào tân.', 'Đoàn Thanh niên VKU', NOW() + INTERVAL '7 days', '11:30', 'Sân trung tâm', TRUE, 500, 180),
  ('22222222-2222-4222-8222-222222222203', 'Seminar On-Device AI & ML Kit', 'SEMINAR · AI DI ĐỘNG', 'Ứng dụng Google ML Kit OCR và TFLite chạy offline trên smartphone.', 'TS. Nguyễn Thanh Tuấn', NOW() + INTERVAL '10 days', '16:00', 'Phòng B203', TRUE, 80, 15)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.campus_locations (id, name, zone, building_code, description, operating_hours, floor_info, map_x, map_y)
VALUES
  ('33333333-3333-4333-8333-333333333301', 'Tòa A · Khu Hành chính', 'service', 'Tòa A', 'Phòng Đào tạo, Công tác sinh viên & Hội trường A', '07:00 – 17:30', 'Tầng 1–4', 0.28, 0.35),
  ('33333333-3333-4333-8333-333333333302', 'Tòa B · Khu Giảng đường', 'academic', 'Tòa B', 'Phòng B203, B204, B205 & các phòng lab thực hành', '06:30 – 21:00', 'Tầng 1–5', 0.56, 0.32),
  ('33333333-3333-4333-8333-333333333303', 'Tòa C · Trung tâm Nghiên cứu', 'academic', 'Tòa C', 'Phòng tự học C105 và phòng lab AI/IoT', '07:00 – 20:30', 'Tầng 1–4', 0.72, 0.52),
  ('33333333-3333-4333-8333-333333333304', 'Thư viện trung tâm', 'academic', 'TV', 'Không gian tự học yên tĩnh, máy lạnh & wifi tốc độ cao', '07:30 – 21:00', 'Tầng 1–3', 0.45, 0.62),
  ('33333333-3333-4333-8333-333333333305', 'Nhà xe khu B', 'parking', 'NX-B', 'Bãi gửi xe máy sinh viên quẹt thẻ thông minh', '06:00 – 22:00', 'Tầng trệt', 0.22, 0.76)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.study_rooms (id, name, building, capacity_range, facilities)
VALUES
  ('44444444-4444-4444-8444-444444444401', 'Phòng B203', 'Tòa B', '4–6 người', '{"Máy chiếu","Bảng trắng","Điều hòa"}'),
  ('44444444-4444-4444-8444-444444444402', 'Phòng C105', 'Tòa C', '2–4 người', '{"Ổ điện","Wifi","Yên tĩnh"}'),
  ('44444444-4444-4444-8444-444444444403', 'Phòng Thảo luận 02', 'Thư viện', '6–8 người', '{"Màn hình lớn","Bảng trắng","Cách âm"}')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.quiz_questions (id, course_name, question, options, correct_index, explanation)
VALUES
  ('55555555-5555-4555-8555-555555555501', 'Cơ sở dữ liệu', 'Khóa chính (Primary Key) trong cơ sở dữ liệu quan hệ có đặc điểm gì?', '["Có thể trùng giữa các bản ghi","Xác định duy nhất mỗi bản ghi và không NULL","Chỉ dùng khi tạo liên kết bảng","Có thể để trống trong mọi trường hợp"]'::jsonb, 1, 'Khóa chính phải là duy nhất (UNIQUE) và không được chứa giá trị NULL để định danh từng bản ghi.'),
  ('55555555-5555-4555-8555-555555555502', 'Cơ sở dữ liệu', 'Khóa ngoại (Foreign Key) dùng để làm gì?', '["Mã hóa dữ liệu bảng","Liên kết và đảm bảo toàn vẹn tham chiếu giữa các bảng","Tăng tốc độ gõ phím","Xóa toàn bộ bảng tự động"]'::jsonb, 1, 'Khóa ngoại trỏ tới khóa chính của bảng khác nhằm đảm bảo toàn vẹn tham chiếu.'),
  ('55555555-5555-4555-8555-555555555503', 'Thiết kế UI/UX', 'Nguyên tắc tương phản (Contrast) trong thiết kế giao diện giúp ích gì nhất?', '["Làm file thiết kế nặng hơn","Tăng khả năng đọc và phân cấp thông tin rõ ràng","Ẩn toàn bộ nút bấm","Thay thế màu sắc thương hiệu"]'::jsonb, 1, 'Tương phản tốt giúp chữ dễ đọc và làm nổi bật hành động chính (CTA).'),
  ('55555555-5555-4555-8555-555555555504', 'Lập trình di động', 'Trong Clean Architecture, tầng Domain được phép import thư viện nào?', '["package:flutter/material.dart","package:sqflite/sqflite.dart","Pure Dart / fpdart / equatable","package:http/http.dart"]'::jsonb, 2, 'Tầng Domain chỉ chứa logic nghiệp vụ thuần túy, hoàn toàn độc lập với UI, DB và HTTP.'),
  ('55555555-5555-4555-8555-555555555505', 'Lập trình di động', 'Frame Throttling khi chạy OCR trực tiếp trên camera nhằm mục đích gì?', '["Làm mờ ảnh camera","Giảm tải suy luận, tránh nghẽn RAM và giữ UI mượt 60fps","Tăng dung lượng file APK","Tắt quyền camera"]'::jsonb, 1, 'Giới hạn xử lý khoảng 2.5 FPS (400ms/khung) giúp thiết bị không bị tràn hàng đợi OCR và OOM.')
ON CONFLICT (id) DO NOTHING;

-- =============================================================================
-- 2. RPC: SEED 30+ REALISTIC VIETNAMESE DEMO RECORDS FOR CURRENT LOGGED-IN USER
-- Call via: supabase.rpc('seed_capgo_demo_for_current_user')
-- =============================================================================
CREATE OR REPLACE FUNCTION public.seed_capgo_demo_for_current_user()
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  uid UUID := auth.uid();
  existing_tx INT;
  sem1 UUID := uuid_generate_v4();
  sem2 UUID := uuid_generate_v4();
  sem3 UUID := uuid_generate_v4();
  sem4 UUID := uuid_generate_v4();
  c_uiux UUID := uuid_generate_v4();
  c_db UUID := uuid_generate_v4();
  c_mob UUID := uuid_generate_v4();
  c_pm UUID := uuid_generate_v4();
  c_sec UUID := uuid_generate_v4();
  conv_uiux UUID := uuid_generate_v4();
  deck_db UUID := uuid_generate_v4();
  deck_uiux UUID := uuid_generate_v4();
  doc_note UUID := uuid_generate_v4();
  fund_uiux UUID := uuid_generate_v4();
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT COUNT(*) INTO existing_tx FROM public.transactions WHERE user_id = uid;
  IF existing_tx > 0 THEN
    RETURN 'already_seeded';
  END IF;

  -- Profile update
  UPDATE public.profiles
  SET full_name = 'Nguyễn An',
      student_id = 'SV240001',
      class_name = 'CNTT 24A',
      major = 'Công nghệ thông tin',
      university = 'Đại học CNTT & TT Việt - Hàn (VKU)',
      bio = 'Học cùng nhau, tiến bộ mỗi ngày.'
  WHERE id = uid;

  -- Posts (3)
  INSERT INTO public.posts (author_id, content, topic, hashtags, visibility, likes_count, comments_count) VALUES
    (uid, 'Một góc học tập, một chút bình yên. Mình vừa hoàn thành prototype CapGo đầu tiên cùng nhóm UI/UX!', 'Chia sẻ học tập', '{"CapGo","UIUX","HocCungNhau"}', 'class', 24, 6),
    (uid, 'Chia sẻ bộ câu hỏi ôn tập SQL JOIN và chuẩn hóa dữ liệu cho kỳ thi giữa kỳ môn Cơ sở dữ liệu.', 'Tài liệu môn học', '{"CSDL","SQL","VKU"}', 'public', 18, 4),
    (uid, 'Chiều nay 14:00 nhóm mình ngồi ở Thư viện tầng 2, bạn nào học Mobile Cross-Platform ghé trao đổi nhé!', 'Học nhóm', '{"Flutter","CrossPlatform"}', 'friends', 11, 2);

  -- Notifications (5)
  INSERT INTO public.notifications (user_id, type, title, body, target_route, is_read) VALUES
    (uid, 'deadline', 'Lab5 sắp đến hạn', 'Thiết kế UI/UX · Còn 1 ngày để nộp bài nhóm.', '/study/deadlines', FALSE),
    (uid, 'message', 'Minh Anh đã nhắn cho bạn', 'Mình gửi ảnh tham khảo giao diện Paper & Coffee nhé.', '/chat', FALSE),
    (uid, 'like', 'Linh thích bài viết của bạn', 'Một góc học tập, một chút bình yên.', '/home', FALSE),
    (uid, 'document', 'Tài liệu mới trong nhóm', 'Slide Cross-Platform tuần 11 (On-Device AI) đã được cập nhật.', '/study/documents', TRUE),
    (uid, 'grade', 'Điểm môn Thiết kế UI/UX đã cập nhật', 'Điểm tổng kết: 8.70 (Điểm A−)', '/study/gpa', TRUE);

  -- Group Conversation + Messages + Poll
  INSERT INTO public.conversations (id, title, is_group, created_by, last_message_text, last_message_at)
  VALUES (conv_uiux, 'Nhóm UI/UX · CapGo', TRUE, uid, 'Mọi người kiểm tra luồng Offline Sync và OCR hóa đơn nhé!', NOW());

  INSERT INTO public.conversation_members (conversation_id, user_id, role, status)
  VALUES (conv_uiux, uid, 'admin', 'active');

  INSERT INTO public.messages (conversation_id, sender_id, content, is_pinned, pin_category) VALUES
    (conv_uiux, uid, 'Chốt mood Paper & Coffee: Nền kem #FFFDFA, chữ #302A24, nhấn caramel #A77751.', TRUE, 'decision'),
    (conv_uiux, uid, 'Nộp bản hoàn thiện CapGo trước hạn bảo vệ 14/12!', TRUE, 'document'),
    (conv_uiux, uid, 'Mọi người kiểm tra luồng Offline Sync và OCR hóa đơn nhé!', FALSE, 'general');

  INSERT INTO public.group_polls (conversation_id, creator_id, question, options, closes_at)
  VALUES (
    conv_uiux, uid,
    'Cả nhóm ôn bài và ráp code ở đâu chiều nay?',
    '[{"id":"1","text":"Thư viện · Tầng 2","votes":2},{"id":"2","text":"Phòng tự học B203","votes":1},{"id":"3","text":"Quán cà phê gần VKU","votes":0}]'::jsonb,
    NOW() + INTERVAL '2 days'
  );

  -- Schedule Events (4)
  INSERT INTO public.schedule_events (user_id, title, notes, location, color_hex, start_time, repeat_rule) VALUES
    (uid, 'Học nhóm CapGo', 'Ráp khung Clean Architecture và SQLite Sync.', 'Thư viện · Tầng 2', '#A77751', NOW() + INTERVAL '3 hours', 'none'),
    (uid, 'Lập trình di động đa nền tảng', 'Thuyết trình Capstone & Demo thiết bị thật.', 'Phòng B203', '#302A24', NOW() + INTERVAL '1 day', 'weekly'),
    (uid, 'Kiểm tra giữa kỳ Cơ sở dữ liệu', 'Ôn 5 chủ đề: ERD, Đại số quan hệ, SQL JOIN, Chuẩn hóa.', 'Phòng B205', '#8C4A32', NOW() + INTERVAL '4 days', 'none'),
    (uid, 'Workshop Flutter cơ bản', 'Mang laptop cài sẵn Flutter SDK.', 'Hội trường A', '#5B7A5E', NOW() + INTERVAL '3 days', 'none');

  -- Semesters (4 for GPA chart)
  INSERT INTO public.semesters (id, user_id, name, academic_year, target_gpa, is_current, sort_order) VALUES
    (sem1, uid, 'HK I · 24–25', '2024–2025', 3.00, FALSE, 1),
    (sem2, uid, 'HK II · 24–25', '2024–2025', 3.10, FALSE, 2),
    (sem3, uid, 'HK I · 25–26', '2025–2026', 3.30, FALSE, 3),
    (sem4, uid, 'HK I · 26–27', '2026–2027', 3.40, TRUE, 4);

  -- Courses (5)
  INSERT INTO public.courses (id, user_id, semester_id, code, name, credits, instructor, schedule_slot, room, completion_percent, final_score_10, gpa_4, letter_grade) VALUES
    (c_uiux, uid, sem4, 'UXD101', 'Thiết kế UI/UX', 3, 'ThS. Lê Minh', 'Thứ Tư · 07:30–09:30', 'B203', 85, 8.7, 3.7, 'A−'),
    (c_db, uid, sem4, 'DBS201', 'Cơ sở dữ liệu', 3, 'ThS. Nguyễn Hải', 'Thứ Ba · 07:30–10:00', 'B203', 70, 8.2, 3.3, 'B+'),
    (c_mob, uid, sem4, 'MOB301', 'Lập trình di động', 3, 'TS. Nguyễn Thanh Tuấn', 'Thứ Năm · 13:30–16:00', 'B204', 90, 9.0, 4.0, 'A'),
    (c_pm, uid, sem4, 'PMT202', 'Quản trị dự án', 3, 'ThS. Trần Hà', 'Thứ Sáu · 07:30–10:00', 'C105', 75, 8.1, 3.2, 'B+'),
    (c_sec, uid, sem4, 'SEC302', 'Bảo mật & an toàn', 3, 'TS. Phạm Dũng', 'Thứ Bảy · 08:00–10:30', 'B205', 60, 7.9, 3.0, 'B');

  -- Exams (2)
  INSERT INTO public.exams (user_id, course_id, course_code, course_name, exam_type, exam_date, duration_minutes, weight_percent, room, seat_number, topics) VALUES
    (uid, c_db, 'DBS201', 'Cơ sở dữ liệu', 'KIỂM TRA GIỮA KỲ', NOW() + INTERVAL '4 days', 90, 40, 'Phòng B203', '024', '[{"title":"01 Mô hình quan hệ & khóa","done":true},{"title":"02 Đại số quan hệ","done":true},{"title":"03 Truy vấn SQL & JOIN","done":false},{"title":"04 Chuẩn hóa dữ liệu","done":false},{"title":"05 Giao dịch (Transaction)","done":false}]'::jsonb),
    (uid, c_mob, 'MOB301', 'Lập trình di động', 'BẢO VỆ CAPSTONE', NOW() + INTERVAL '4 days', 15, 60, 'Hội trường A', 'Nhóm 04', '[{"title":"Clean Architecture 3 lớp","done":true},{"title":"Offline-First SQLite Sync","done":true},{"title":"On-Device AI ML Kit OCR","done":false}]'::jsonb);

  -- Deadlines (4 covering all 4 statuses)
  INSERT INTO public.deadlines (user_id, course_id, course_name, title, description, due_at, status) VALUES
    (uid, c_uiux, 'Thiết kế UI/UX', 'Hoàn thành Prototype CapGo', 'Xuất file Figma 9 phân hệ và áp dụng mood Paper & Coffee.', NOW() + INTERVAL '1 day', 'in_progress'),
    (uid, c_db, 'Cơ sở dữ liệu', 'Bài tập SQL JOIN & Subquery', 'Giải 15 câu truy vấn SQL và nộp file PDF.', NOW() + INTERVAL '3 days', 'todo'),
    (uid, c_mob, 'Lập trình di động', 'Nộp báo cáo Clean Architecture', 'Đóng gói bản Release APK và CI workflow.', NOW() - INTERVAL '2 days', 'submitted'),
    (uid, c_pm, 'Quản trị dự án', 'Biên bản họp Sprint 1', 'Tổng hợp bảng phân công công việc 3 thành viên.', NOW() - INTERVAL '1 day', 'overdue');

  -- Study Sessions (3 Pomodoro)
  INSERT INTO public.study_sessions (user_id, course_id, topic, mode, duration_minutes, started_at) VALUES
    (uid, c_db, 'Cơ sở dữ liệu · SQL JOIN', 'focus', 25, NOW() - INTERVAL '2 days'),
    (uid, c_mob, 'Flutter · Clean Architecture', 'focus', 50, NOW() - INTERVAL '1 day'),
    (uid, c_uiux, 'UI/UX · Design System Paper & Coffee', 'focus', 25, NOW() - INTERVAL '3 hours');

  -- Flashcard Decks (2) + Cards (6)
  INSERT INTO public.flashcard_decks (id, user_id, course_name, title, description, retention_percent) VALUES
    (deck_db, uid, 'Cơ sở dữ liệu', 'Khóa, SQL & chuẩn hóa', 'Ôn tập trọng tâm giữa kỳ CSDL', 65),
    (deck_uiux, uid, 'Thiết kế UI/UX', 'Nguyên tắc & phương pháp', 'Hệ thống thuật ngữ UX/UI cơ bản', 80);

  INSERT INTO public.flashcards (deck_id, user_id, front_text, back_text, tags, difficulty) VALUES
    (deck_db, uid, 'Khóa ngoại (Foreign Key) được dùng để làm gì?', 'Liên kết dữ liệu và đảm bảo toàn vẹn tham chiếu giữa các bảng.', '{"CSDL","Khóa"}', 'easy'),
    (deck_db, uid, 'Dạng chuẩn 3NF yêu cầu điều kiện gì?', 'Đạt 2NF và không có phụ thuộc bắc cầu giữa các thuộc tính không khóa.', '{"CSDL","Chuẩn hóa"}', 'medium'),
    (deck_db, uid, 'INNER JOIN khác LEFT JOIN ở điểm nào?', 'INNER JOIN chỉ lấy bản ghi khớp cả 2 bảng; LEFT JOIN giữ toàn bộ bảng bên trái.', '{"SQL"}', 'easy'),
    (deck_uiux, uid, 'UX là viết tắt của cụm từ nào?', 'User Experience — Trải nghiệm tổng thể của người dùng khi sử dụng sản phẩm.', '{"UI/UX","Cơ bản"}', 'easy'),
    (deck_uiux, uid, 'Quy tắc 60-30-10 trong phối màu là gì?', '60% màu chủ đạo (nền), 30% màu phụ, 10% màu nhấn (CTA).', '{"Màu sắc"}', 'medium'),
    (deck_uiux, uid, 'Fitts Law nói về điều gì?', 'Thời gian chạm tới mục tiêu phụ thuộc vào khoảng cách và kích thước vùng chạm.', '{"UX Law"}', 'hard');

  -- Documents (3) + Version History (2)
  INSERT INTO public.documents (id, user_id, course_id, course_name, title, doc_type, content_text, mindmap_json, tags, is_saved, page_count, current_page) VALUES
    (doc_note, uid, c_mob, 'Lập trình di động', 'Tổng hợp kiến thức Flutter & Clean Architecture', 'note', 'Clean Architecture chia 3 lớp: Presentation, Domain (pure Dart), Data. Dùng Either<Failure, T> và GetIt.', NULL, '{"Flutter","Tuần 9"}', TRUE, 1, 1),
    (uuid_generate_v4(), uid, c_db, 'Cơ sở dữ liệu', 'Giáo trình Cơ sở dữ liệu · Chương 3', 'pdf', 'Chương 3: Mô hình dữ liệu quan hệ, khóa chính và khóa ngoại.', NULL, '{"PDF","CSDL"}', TRUE, 48, 12),
    (uuid_generate_v4(), uid, c_db, 'Cơ sở dữ liệu', 'Sơ đồ tư duy Cơ sở dữ liệu', 'mindmap', '5 nhánh kiến thức trọng tâm CSDL', '{"root":"Cơ sở dữ liệu","nodes":[{"id":"1","label":"Khái niệm","x":0.2,"y":0.25},{"id":"2","label":"Phân loại","x":0.8,"y":0.25},{"id":"3","label":"SQL JOIN","x":0.2,"y":0.75},{"id":"4","label":"Chuẩn hóa 3NF","x":0.8,"y":0.75}]}'::jsonb, '{"Mindmap"}', FALSE, 1, 1);

  INSERT INTO public.document_versions (document_id, user_id, version_number, summary, content_snapshot) VALUES
    (doc_note, uid, 1, 'Tạo ghi chú cơ bản về StatefulWidget', 'StatefulWidget và vòng đời setState().'),
    (doc_note, uid, 2, 'Bổ sung Clean Architecture & Either<Failure, T>', 'Clean Architecture chia 3 lớp: Presentation, Domain (pure Dart), Data.');

  -- Finance Transactions (6)
  INSERT INTO public.transactions (user_id, type, amount, category, note, merchant_name, transaction_date) VALUES
    (uid, 'income', 4000000, 'Thu nhập', 'Gia đình hỗ trợ tháng 12', 'Chuyển khoản', NOW() - INTERVAL '9 days'),
    (uid, 'income', 2000000, 'Thu nhập', 'Học bổng khuyến khích học tập', 'VKU', NOW() - INTERVAL '6 days'),
    (uid, 'expense', 2000000, 'Nhà trọ', 'Tiền phòng trọ tháng 12', 'Khu trọ Ngũ Hành Sơn', NOW() - INTERVAL '5 days'),
    (uid, 'expense', 500000, 'Học phí', 'Mua giáo trình và in tài liệu đồ án', 'Nhà sách VKU', NOW() - INTERVAL '4 days'),
    (uid, 'expense', 50000, 'Ăn uống', 'Cơm gà ăn trưa tại căn tin', 'BẾP NHỎ SINH VIÊN', NOW() - INTERVAL '1 day'),
    (uid, 'expense', 20000, 'Di chuyển', 'Đi xe buýt đến trường', 'Danabus', NOW() - INTERVAL '6 hours');

  -- Budgets (5)
  INSERT INTO public.budgets (user_id, category, month_key, limit_amount) VALUES
    (uid, 'Ăn uống', TO_CHAR(NOW(), 'YYYY-MM'), 1800000),
    (uid, 'Nhà trọ', TO_CHAR(NOW(), 'YYYY-MM'), 2000000),
    (uid, 'Học phí', TO_CHAR(NOW(), 'YYYY-MM'), 1000000),
    (uid, 'Giải trí', TO_CHAR(NOW(), 'YYYY-MM'), 250000),
    (uid, 'Di chuyển', TO_CHAR(NOW(), 'YYYY-MM'), 400000);

  -- Savings Goals (2)
  INSERT INTO public.savings_goals (user_id, title, target_amount, current_amount, target_date, monthly_suggestion) VALUES
    (uid, 'Mua laptop học tập', 8000000, 3000000, CURRENT_DATE + 150, 1000000),
    (uid, 'Quỹ du lịch Đà Lạt', 2000000, 850000, CURRENT_DATE + 90, 400000);

  -- Recurring Transactions (2)
  INSERT INTO public.recurring_transactions (user_id, title, type, amount, category, frequency, day_of_period, next_due_date) VALUES
    (uid, 'Tiền trọ hằng tháng', 'expense', 2000000, 'Nhà trọ', 'monthly', 1, CURRENT_DATE + 20),
    (uid, 'Gói lưu trữ đám mây', 'expense', 39000, 'Khác', 'monthly', 5, CURRENT_DATE + 25);

  -- Group Fund & Debt
  INSERT INTO public.group_funds (id, creator_id, group_name, balance, member_names)
  VALUES (fund_uiux, uid, 'Quỹ chung · Nhóm UI/UX', 1250000, '{"Nguyễn An","Minh Anh","Tuấn Nguyễn"}');

  INSERT INTO public.group_fund_entries (fund_id, user_id, member_name, entry_type, amount, description, confirmed_count) VALUES
    (fund_uiux, uid, 'Minh Anh', 'contribution', 400000, 'Đóng góp quỹ in ấn báo cáo', 3),
    (fund_uiux, uid, 'Nguyễn An', 'expense', 180000, 'Mua dụng cụ và giấy note họp nhóm', 3);

  INSERT INTO public.debt_records (user_id, counterparty_name, direction, amount, description, due_date) VALUES
    (uid, 'Minh Anh', 'payable', 180000, 'Tiền in ấn tài liệu UI/UX', CURRENT_DATE + 5),
    (uid, 'Hoàng Nam', 'receivable', 120000, 'Chia hóa đơn ăn tối sau buổi họp nhóm', CURRENT_DATE + 3);

  -- Lost & Found (2)
  INSERT INTO public.lost_found_items (user_id, item_type, title, location, description) VALUES
    (uid, 'lost', 'Tìm ví da màu nâu', 'Thư viện trung tâm', 'Ví da nâu, có thẻ sinh viên CNTT 24A và giấy tờ.'),
    (uid, 'found', 'Nhặt được thẻ sinh viên VKU', 'Tòa A · Khu Hành chính', 'Nhặt được ở hành lang tầng 1 sáng nay, liên hệ nhận lại.');

  -- Game Leaderboard Seed (2)
  INSERT INTO public.game_scores (user_id, player_name, game_type, mode_or_size, duration_seconds, moves_count, score, won) VALUES
    (uid, 'Nguyễn An', 'sliding_puzzle', '3x3', 68, 24, 920, TRUE),
    (uid, 'Nguyễn An', 'xo', 'medium', 35, 7, 100, TRUE);

  RETURN 'seeded_successfully';
END;
$$;
