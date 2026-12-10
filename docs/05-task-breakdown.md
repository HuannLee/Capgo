# Bảng phân công công việc 3 thành viên — Sprint 4 ngày (B4)

> [!IMPORTANT]
> **CẢNH BÁO ĐỎ VỀ UX/UI & KIẾN TRÚC (BẮT BUỘC ĐỌC TRƯỚC KHI CODE):**
> 1. **Bám sát giao diện Figma 100%:** Dự án này làm song song cho cả học phần **UX/UI** và **Cross-Platform**. Mọi thành viên phải mở đúng màn hình trên Figma (`Backup Main 4 - UpgradedPrototype`), dùng đúng màu sắc trong `lib/core/constants/app_colors.dart` (`Paper & Coffee`), font `Inter`, bo góc `12px`/`16px`, icon nét mảnh và câu chữ tiếng Việt như Figma. Chỉ chỉnh sửa nhẹ nếu thật sự cần cho kỹ thuật hoặc responsive.
> 2. **Clean Architecture 3 lớp:** Mỗi phân hệ chia rõ `domain/` (pure Dart, cấm import Flutter/SQLite/Supabase) → `data/` → `presentation/`. Xử lý lỗi bằng `Either<Failure, T>`.
> 3. **Offline-First & Không giẫm chân nhau:** Mọi dữ liệu cá nhân ghi qua SQLite + `SyncEngine` để demo được chế độ máy bay. Chỉ sửa code trong thư mục phân hệ mình sở hữu theo hướng dẫn Git ở [04-git-workflow.md](file:///c:/DontTouchMe/Year_4_HK1/CrossPlatform/CapGo/docs/04-git-workflow.md).

---

## 1. Tổng quan phân công 3 thành viên

| Thành viên | Vai trò & Luồng sở hữu | Thư mục code | Phân hệ phụ trách |
| :--- | :--- | :--- | :--- |
| **Thành viên 1 (Leader)** | Core + Auth + Social & Community | `lib/core/`, `auth/`, `feed/`, `chat/`, `community/` | **01** (đã dựng khung), **02**, **03**, **04** |
| **Thành viên 2** | Học tập, Công cụ, Điểm số & AI OCR tài liệu | `lib/features/study/` | **05** (`05.01` → `05.45`) |
| **Thành viên 3** | Tài chính, AI OCR hóa đơn, Game, Cá nhân & QA | `lib/features/finance/`, `games/`, `profile/`, `testing_states/` | **06**, **07**, **08**, **09** |

---

## 2. Chi tiết Task theo từng Thành viên & từng Ngày (10/12 – 14/12/2026)

### 2.1. Thành viên 1 (Leader) — Core, Auth & Luồng A (`01`, `02`, `03`, `04`)

| Mã Task | Phân hệ / Màn Figma | Nhánh Git gợi ý | Bảng DB liên quan | Định nghĩa hoàn thành (DoD) |
| :--- | :--- | :--- | :--- | :--- |
| **TV1-01** (Ngày 1) | Dựng khung Core, Supabase, SQLite, Auth (`01.01`, `01.02`, `01.04`/`01.05`) | `main` / `develop` | `profiles`, `local_sync_queue` | App chạy 5 tab, đăng nhập/đăng ký thật & demo offline hoạt động |
| **TV1-02** (Ngày 2) | **Phân hệ 02** (`02.01`–`02.06`): Bảng tin, Tạo bài viết + ảnh, Bình luận lồng nhau + thả tim, Tìm kiếm & Bộ lọc lớp, Thông báo deep-link | `feat/tv1-feed` | `posts`, `post_likes`, `post_comments`, `notifications`, `search_history` | Đăng bài lưu DB thật, thích/bình luận realtime/cache offline, bấm thông báo nhảy đúng tab |
| **TV1-03** (Ngày 2–3) | **Phân hệ 03 phần Chat & Bạn bè** (`03.01`–`03.06a`, `03.13`–`03.27`): Chat 1-1 & nhóm, gửi nhiều ảnh/file, ghim tin nhắn, Bình chọn nhóm, Tin nhắn hẹn giờ, Phân quyền 3 vai trò, Kết bạn & Nhóm bạn | `feat/tv1-chat-friends` | `conversations`, `conversation_members`, `messages`, `group_polls`, `friendships`, `friend_lists` | Nhắn tin qua Supabase Realtime, tạo bình chọn và ghim tin nhắn chạy thật |
| **TV1-04** (Ngày 3) | **Phân hệ 03 Video Call** (`03.07`–`03.12`): Đổ chuông, Cuộc gọi đến, Phòng gọi nhóm `flutter_webrtc` (signaling qua Supabase Realtime), Mời bạn, Đánh giá sau cuộc gọi | `feat/tv1-webrtc` | `call_sessions` | Kết nối camera/mic thật qua WebRTC giữa 2 thiết bị hoặc giả lập loopback khi test 1 máy |
| **TV1-05** (Ngày 3–4) | **Phân hệ 04** (`04.01`–`04.12`): Cộng đồng xét duyệt, Báo cáo vi phạm, Sự kiện + **Vé QR Code (`qr_flutter` + ML Kit Barcode check-in)**, Bản đồ khuôn viên, Đặt phòng tự học, Đồ thất lạc | `feat/tv1-community` | `communities`, `community_members`, `content_reports`, `campus_events`, `event_registrations`, `campus_locations`, `study_rooms`, `room_bookings`, `lost_found_items` | Đăng ký sự kiện sinh mã QR thật, quét check-in được, đặt phòng lưu DB |

---

### 2.2. Thành viên 2 — Luồng B: Học tập & On-Device AI OCR (`05`)

| Mã Task | Phân hệ / Màn Figma | Nhánh Git gợi ý | Bảng DB liên quan | Định nghĩa hoàn thành (DoD) |
| :--- | :--- | :--- | :--- | :--- |
| **TV2-01** (Ngày 1–2) | **Tổng quan & Lịch biểu** (`05.01`–`05.10`): Dashboard học tập, Lịch Ngày/Tuần/Tháng, Thêm/Sửa/Xóa sự kiện với 10 chế độ lặp + nhắc nhở cục bộ | `feat/tv2-calendar` | `schedule_events` | Thêm lịch khi bật Airplane Mode vẫn lưu SQLite và tự sync khi có mạng |
| **TV2-02** (Ngày 2) | **Kế hoạch học kỳ, Xếp TKB & Lịch thi** (`05.11`–`05.14`): Quản lý môn học kỳ, **tự động cảnh báo trùng lịch TKB**, Lịch thi đếm ngược + Hồ sơ kỳ thi & checklist ôn tập | `feat/tv2-timetable-exam` | `semesters`, `courses`, `exams` | Chọn lớp trùng giờ phải báo cảnh báo đỏ giống `05.12` |
| **TV2-03** (Ngày 2) | **Deadline & Môn học** (`05.15`–`05.19`): Lọc 4 trạng thái deadline, chi tiết bài tập + `file_picker` đính kèm nộp bài, trang tài liệu môn (Syllabus/Slide/Meet) | `feat/tv2-deadlines` | `deadlines`, `courses` | Nộp file thật (lưu Storage hoặc đường dẫn cục bộ khi offline), cập nhật trạng thái `submitted` |
| **TV2-04** (Ngày 2–3) | **Điểm số & GPA** (`05.20`–`05.28`): Nhập/sửa điểm thành phần, chỉnh trọng số (bắt buộc tổng = 100%), quy đổi thang 4/chữ, **Dự đoán GPA kỳ tới**, biểu đồ tiến độ GPA bằng **`CustomPainter`** | `feat/tv2-gpa` | `semesters`, `courses` | Tính toán chính xác, vẽ chart mượt 60fps, có Unit test công thức GPA |
| **TV2-05** (Ngày 3) | **Tự học, Pomodoro, Flashcard & Quiz** (`05.29`–`05.36a`): Thống kê streak, Lập kế hoạch ôn tập, **Pomodoro** (âm thanh mưa `audioplayers` + báo cáo tuần), **Flashcard SRS** (Khó/Tạm ổn/Đã nhớ), **Quiz trắc nghiệm** đếm ngược & giải thích | `feat/tv2-pomodoro-quiz` | `study_sessions`, `flashcard_decks`, `flashcards`, `quiz_questions` | Pomodoro chạy nền chính xác, Flashcard tính lịch ôn lại, Quiz chấm điểm thật |
| **TV2-06** (Ngày 3–4) | **Tài liệu, PDF, Mindmap & On-Device AI OCR** (`05.37`–`05.45`): Thư viện tài liệu, Trình đọc & Chú thích PDF (`pdfx` + overlay JSON theo trang), Soạn ghi chú tự động lưu, **Mindmap** (`InteractiveViewer` + `CustomPainter`), **Quét OCR ML Kit (`05.43`)** (Frame Throttling 400ms + Review Sheet + đo Latency ms + xuất PDF `printing`), Lịch sử phiên bản & khôi phục | `feat/tv2-docs-ocr` | `documents`, `document_versions` | Quét chữ từ camera/ảnh thật trên điện thoại offline, hiển thị thời gian ms, xuất PDF được |

---

### 2.3. Thành viên 3 — Luồng C: Tài chính, AI Hóa đơn, Game, Cá nhân & QA (`06`, `07`, `08`, `09`)

| Mã Task | Phân hệ / Màn Figma | Nhánh Git gợi ý | Bảng DB liên quan | Định nghĩa hoàn thành (DoD) |
| :--- | :--- | :--- | :--- | :--- |
| **TV3-01** (Ngày 2) | **Thu chi cá nhân & On-Device OCR Hóa đơn** (`06.01`–`06.07`): Tổng quan số dư/thu/chi, biểu đồ Donut **`CustomPainter`**, Thêm/Sửa/Xóa giao dịch 8 danh mục + ảnh hóa đơn, tích hợp **`OcrService` + `ReceiptParser` (Regex VND/Ngày)** + Review Sheet xác nhận | `feat/tv3-finance-ocr` | `transactions` | Chụp/chọn ảnh hóa đơn tự tách được số tiền VND & ngày, lưu offline & sync Supabase |
| **TV3-02** (Ngày 2–3) | **Ngân sách, Báo cáo, Tiết kiệm, Định kỳ & Tài chính nhóm** (`06.08`–`06.17`): Hạn mức danh mục + cảnh báo 80%/vượt mức, Báo cáo Tuần/Tháng/HK (`CustomPainter` Bar chart), Hũ tiết kiệm, Giao dịch định kỳ, Quỹ chung nhóm, Chia hóa đơn (đều/tiền/%), Đối soát công nợ | `feat/tv3-finance-group` | `budgets`, `savings_goals`, `recurring_transactions`, `group_funds`, `group_fund_entries`, `bill_splits`, `debt_records` | Cảnh báo vượt ngân sách chuẩn xác, chia hóa đơn tự sinh bản ghi công nợ |
| **TV3-03** (Ngày 3) | **Phân hệ 07 — Minigame** (`07.01`–`07.10`): Hub giải trí, Luật chơi, Bảng xếp hạng thật từ `game_scores`, **Game XO 3×3** (AI Dễ/Vừa/Khó dùng Minimax + 2 người cùng máy), **Game Xếp hình trượt** (3×3, 4×4, 5×5 có kiểm tra tính giải được + đếm giờ/lượt + tạm dừng) | `feat/tv3-games` | `game_scores` | Chơi mượt 60fps, lưu kỷ lục lên BXH thật |
| **TV3-04** (Ngày 3–4) | **Phân hệ 08 — Hồ sơ & Cài đặt hệ thống** (`08.01`–`08.17`): Trang cá nhân (Hoạt động/Đã lưu/Ảnh), Sửa hồ sơ & Avatar, Kho nội dung đã lưu, Thông tin SV, Quyền riêng tư, Đổi mật khẩu, Danh sách chặn, **Nút Xóa tài khoản & toàn bộ dữ liệu (`08.07`)**, Cài đặt thông báo & lịch nhắc, **Dark Mode + Cỡ chữ**, **Đa ngôn ngữ VI/EN**, Menu | `feat/tv3-profile-settings` | `profiles`, `blocked_users`, `saved_items` | Bật Dark Mode / đổi tiếng Anh áp dụng toàn app tức thì; nút xóa tài khoản gọi `delete_my_account()` thật |
| **TV3-05** (Ngày 4) | **Phân hệ 09 & QA/Release**: Màn hình/luồng kiểm thử Validation (`09.00`–`09.06`), Empty states, viết bổ sung Unit/Widget tests & Maestro E2E `.maestro/`, kiểm tra dữ liệu mẫu tiếng Việt (20+ dòng), build **Signed Release APK** | `feat/tv3-qa-release` | Toàn bộ bảng | `flutter analyze` 0 lỗi, `flutter test` xanh 100%, có file `.apk` release ký số để demo |

---

## 3. Prompt mẫu chuẩn cho Thành viên dùng AI hỗ trợ code

Khi giao một task cho AI hỗ trợ trong VS Code / Antigravity, các thành viên copy nguyên khung prompt dưới đây (thay phần `[...]`):

```text
Hãy đọc docs/01-feature-spec.md, docs/02-course-requirements.md và docs/03-architecture-and-db.md trước khi viết code.
Tôi đang làm task [MÃ TASK - TÊN PHÂN HỆ] thuộc thư mục lib/features/[ten_feature]/.
Yêu cầu bắt buộc:
1. Giao diện Flutter phải bám sát thiết kế Figma CapGo (mood Paper & Coffee): dùng token từ AppColors và AppTheme, hỗ trợ cả Light Mode và Dark Mode, bo góc 12px/16px, chữ Inter, tiếng Việt chuẩn như spec.
2. Tuân thủ Clean Architecture 3 lớp (domain pure Dart dùng Equatable & Either<Failure, T> -> data dùng SQLite + SyncEngine + Supabase -> presentation dùng Riverpod Notifier).
3. Mọi thao tác tạo/sửa/xóa phải ghi vào SQLite và đưa vào local_sync_queue để chạy được khi bật Airplane Mode.
4. Không sửa các file của phân hệ khác; nếu cần thêm route hoặc DI, liệt kê rõ để tôi ghép vào app_router.dart và injection_container.dart.
5. Viết kèm ít nhất 2 Unit test (mocktail) cho UseCase hoặc Parser chính.
```
