# Kiến trúc hệ thống, Tech Stack & Cơ sở dữ liệu CapGo (B3)

> [!IMPORTANT]
> **Quy tắc UI/UX Figma:** Dự án CapGo đồng thời phục vụ học phần **Thiết kế UX/UI**, nên toàn bộ màn hình khi code Flutter **phải sử dụng đúng token màu/typography/bo góc** tại `lib/core/constants/app_colors.dart` & `lib/core/theme/app_theme.dart` để giống sát bản Figma `Backup Main 4 - UpgradedPrototype` (mood *Paper & Coffee*). Không tự ý đổi bảng màu hoặc tự chế giao diện khác thiết kế gốc trừ trường hợp bất khả kháng về kỹ thuật.

## 1. Tech Stack chính thức

| Hạng mục | Công nghệ lựa chọn | Lý do bám sát slide môn học & Figma CapGo |
| :--- | :--- | :--- |
| **Framework UI** | **Flutter (Dart 3, Impeller 60/120fps)** | Khớp >90% code mẫu Tuần 7–12; hỗ trợ Material 3 tùy biến Light/Dark Mode theo mood **"Paper & Coffee"** |
| **Kiến trúc** | **Feature-First + Clean Architecture 3 lớp** | Bắt buộc theo rubric VKU Capstone Tuần 9 (`domain/` pure Dart → `data/` → `presentation/`) |
| **State Management** | `flutter_riverpod` (hoặc Provider kết hợp Notifier) | Compile-safe, dễ mock khi viết test (Tuần 8, 9, 13) |
| **Dependency Injection** | `get_it` (`injection_container.dart`) | Chuẩn Service Locator được giảng dạy chi tiết ở Tuần 9 |
| **Error Handling** | `fpdart` (`Either<Failure, T>`) + `equatable` | Functional error handling bắt buộc ở Tuần 9 |
| **Routing** | `go_router` (`ShellRoute` + Deep-link) | 5 tab Bottom Nav (`Home`, `Chat`, `Tiện ích`, `Giải trí`, `Menu`) + điều hướng từ thông báo (Tuần 8) |
| **Backend BaaS** | **Supabase** (`supabase_flutter`: Auth, PostgreSQL, Realtime, Storage) | PostgreSQL + Row-Level Security (RLS) chuẩn Tuần 10; miễn phí và dựng nhanh trong 3 phút |
| **Offline-First Local DB** | `sqflite` + `connectivity_plus` + `uuid` | Nhẹ, không phụ thuộc `build_runner` code-gen giúp 3 người code nhanh trong 4 ngày; đồng bộ 2 chiều qua `local_sync_queue` (LWW) |
| **Bảo mật cục bộ** | `flutter_secure_storage` | Lưu JWT/Session an toàn trong Android Keystore / iOS Keychain (Tuần 10) |
| **On-Device AI (Edge ML)** | `google_mlkit_text_recognition`, `google_mlkit_barcode_scanning`, `camera`, `image_picker` | OCR tài liệu (`05.43`), OCR hóa đơn VND (`06.02`) theo pipeline Frame Throttling 400ms + Regex Parser + Review Sheet (Tuần 11), quét vé QR (`04.08`) |
| **Video Call nhóm** | `flutter_webrtc` + **Supabase Realtime Broadcast** | Gọi video nhóm thật (`03.07`–`03.12`) dùng Supabase làm signaling server, không tốn phí tài khoản thứ 3 |
| **PDF, Mindmap & Biểu đồ** | `pdfx`, `pdf`, `printing`, `file_picker`, `CustomPainter` + `InteractiveViewer` | Đọc & chú thích PDF theo trang (`05.39`–`05.40`), xuất PDF (`05.43`), vẽ biểu đồ GPA/Chi tiêu 60fps (`CustomPainter` Tuần 8), Mindmap (`05.42`) |
| **Thông báo & Đa phương tiện** | `flutter_local_notifications`, `timezone`, `audioplayers`, `qr_flutter` | Nhắc lịch học/deadline (`08.12`), âm thanh mưa nhẹ Pomodoro (`05.31`), xuất mã QR vé sự kiện (`04.08`) |
| **Đa ngôn ngữ & Giao diện** | `flutter_localizations`, `intl`, `ThemeMode`, `textScaler` | Chuyển Sáng/Tối/Hệ thống, cỡ chữ Nhỏ/Vừa/Lớn (`08.13`), Tiếng Việt/English (`08.14`) |
| **Testing & CI/CD** | `flutter_test`, `mocktail`, `.maestro/*.yaml`, GitHub Actions, Fastlane | Đủ 3 tầng Testing Pyramid (Tuần 9) + CI Quality Gate & Release APK ký số (Tuần 12) |

---

## 2. Cấu trúc thư mục chuẩn (`lib/`)

```text
lib/
├── main.dart                         # Global Error Handler (runZonedGuarded), init Supabase, SQLite, GetIt
├── core/
│   ├── constants/                    # AppColors ("Paper & Coffee"), AppStrings, EnvConfig (--dart-define)
│   ├── theme/                        # AppTheme (Light & Dark Material 3, Inter font, textScaler)
│   ├── router/                       # app_router.dart (GoRouter + ShellRoute 5 tabs + auth guard)
│   ├── di/                           # injection_container.dart (GetIt service locator)
│   ├── errors/                       # failures.dart, exceptions.dart
│   ├── network/                      # network_info.dart (connectivity_plus wrapper)
│   ├── database/                     # app_database.dart (SQLite schema + local_sync_queue)
│   ├── sync/                         # sync_engine.dart (LWW bi-directional sync worker)
│   ├── ai/                           # ocr_service.dart (Frame Throttler 400ms), receipt_parser.dart (Regex VND)
│   ├── widgets/                      # CapGoBottomNav, LoadingSkeleton, EmptyStateView, PaperCard
│   └── l10n/                         # Tiếng Việt / English localizations
└── features/
    ├── auth/                         # Phân hệ 01 (tinh giản): Đăng nhập, Đăng ký, Quên/Đặt lại MK
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    ├── feed/                         # Phân hệ 02: Bảng tin, Tạo bài, Bình luận, Tìm kiếm, Thông báo
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    ├── chat/                         # Phân hệ 03: Chat 1-1/Nhóm, Video Call WebRTC, Bình chọn, Hẹn giờ, Bạn bè
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    ├── community/                    # Phân hệ 04: Cộng đồng/CLB, Sự kiện QR, Bản đồ, Đặt phòng, Đồ thất lạc
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    ├── study/                        # Phân hệ 05: Lịch, TKB, Lịch thi, Deadline, GPA, Pomodoro, Flashcard, Quiz, PDF, Mindmap, OCR
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    ├── finance/                      # Phân hệ 06: Thu chi, OCR hóa đơn, Ngân sách, Báo cáo, Tiết kiệm, Định kỳ, Quỹ nhóm, Công nợ
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    ├── games/                        # Phân hệ 07: Hub, XO (AI Dễ/Vừa/Khó + 2P), Sliding Puzzle (3x3/4x4/5x5), BXH
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    ├── profile/                      # Phân hệ 08: Hồ sơ, Lưu trữ, Quyền riêng tư, Xóa tài khoản, Cài đặt, Menu
    │   ├── domain/
    │   ├── data/
    │   └── presentation/
    └── testing_states/               # Phân hệ 09: Màn hình/Showcase kiểm thử lỗi, empty state, dialog xác nhận
        ├── domain/
        ├── data/
        └── presentation/
```

**Quy tắc bất biến (Tuần 9):**
- `domain/` chỉ chứa **pure Dart** (`Entity`, `UseCase`, `Repository` abstract). Cấm tuyệt đối import `flutter/material.dart`, `sqflite`, `supabase_flutter`.
- Mọi thao tác đọc/ghi dữ liệu từ UI chỉ đi qua `Notifier / Controller` → `UseCase` → `Repository` → trả về `Future<Either<Failure, T>>`.

---

## 3. Cơ chế Offline-First & Sync Engine (LWW)

```text
[UI / Notifier]
      │
      ▼
[FeatureRepositoryImpl] (Single Source of Truth)
      ├── Đọc: Trả dữ liệu ngay từ SQLite (0ms) ──► Nếu có mạng, fetch Supabase âm thầm cập nhật SQLite (Stale-While-Revalidate)
      └── Ghi (Online / Offline):
             1. Ghi ngay vào SQLite với updated_at = UTC now()
             2. Thêm bản ghi vào bảng `local_sync_queue`
                (id, table_name, record_id, operation: UPSERT|DELETE, payload_json, updated_at, synced, retry_count)
             3. Nếu NetworkInfo.isConnected == true -> SyncEngine đẩy queue lên Supabase ngay
             4. Nếu Offline (Airplane Mode) -> Lưu queue trên máy; khi có mạng lại, tự động flush queue
```

- **Giải quyết xung đột (Conflict Resolution — Last-Write-Wins):**
  - Mọi bảng đồng bộ đều có cột `updated_at TIMESTAMPTZ` (và `deleted_at` cho soft-delete nếu cần).
  - Khi đồng bộ hai chiều, bản ghi có `updated_at` mới hơn sẽ thắng.
- **Kịch bản demo bảo vệ (Tuần 12–13):** Bật **Airplane Mode** trên điện thoại thật → tạo 1 giao dịch chi tiêu + 1 sự kiện lịch → dữ liệu hiện ngay trong app → tắt Airplane Mode → mở Supabase Table Editor cho Hội đồng thấy bản ghi tự đồng bộ lên cloud.

---

## 4. Thiết kế Cơ sở dữ liệu (44 Bảng PostgreSQL + RLS & Storage)

Toàn bộ schema chuẩn được viết sẵn trong [schema.sql](file:///c:/DontTouchMe/Year_4_HK1/CrossPlatform/CapGo/supabase/schema.sql) và dữ liệu mẫu tiếng Việt trong [seed.sql](file:///c:/DontTouchMe/Year_4_HK1/CrossPlatform/CapGo/supabase/seed.sql).

### 4.1. Danh sách 44 bảng theo 9 phân hệ

| Nhóm / Phân hệ | Bảng (`44 bảng`) | Mục đích chính & Quan hệ |
| :--- | :--- | :--- |
| **01 & 08. User, Hồ sơ & Cài đặt** (3) | `profiles`, `blocked_users`, `saved_items` | Lưu thông tin sinh viên VKU, cấu hình riêng tư, giao diện (Sáng/Tối, cỡ chữ), ngôn ngữ, nhắc nhở, danh sách chặn, mục đã lưu |
| **02. Bảng tin & Thông báo** (5) | `posts`, `post_likes`, `post_comments`, `notifications`, `search_history` | Bài viết (`author_id -> profiles`), lượt thích, bình luận lồng nhau (`parent_id`), thông báo deep-link, lịch sử tìm kiếm |
| **03. Chat, Video Call & Bạn bè** (7) | `friendships`, `friend_lists`, `conversations`, `conversation_members`, `messages`, `group_polls`, `call_sessions` | Kết bạn, phân nhóm bạn, phòng chat 1-1/nhóm, phân quyền `admin/moderator/member`, tin nhắn (ảnh/file/ghim/hẹn giờ), bình chọn nhóm, lịch sử cuộc gọi video |
| **04. Cộng đồng & Đời sống** (9) | `communities`, `community_members`, `content_reports`, `campus_events`, `event_registrations`, `campus_locations`, `study_rooms`, `room_bookings`, `lost_found_items` | Cộng đồng xét duyệt, báo cáo vi phạm, sự kiện + vé QR (`qr_code`), bản đồ khuôn viên, đặt phòng tự học, bảng tin đồ thất lạc |
| **05. Học tập, Công cụ & Điểm** (11) | `schedule_events`, `semesters`, `courses`, `exams`, `deadlines`, `study_sessions`, `flashcard_decks`, `flashcards`, `quiz_questions`, `documents`, `document_versions` | Lịch biểu 10 chế độ lặp, học kỳ & TKB, môn học + điểm thành phần & trọng số JSON, lịch thi, deadline + file nộp, Pomodoro, Flashcard SRS, Quiz, tài liệu PDF/OCR/Mindmap & lịch sử phiên bản |
| **06. Tài chính sinh viên** (8) | `transactions`, `budgets`, `savings_goals`, `recurring_transactions`, `group_funds`, `group_fund_entries`, `bill_splits`, `debt_records` | Thu chi 8 danh mục + ảnh hóa đơn + OCR metadata, hạn mức ngân sách, hũ tiết kiệm, giao dịch định kỳ, quỹ chung nhóm, chia hóa đơn, đối soát công nợ |
| **07. Giải trí & Minigame** (1) | `game_scores` | Lưu kỷ lục thời gian/lượt đi cho `XO` và `Sliding Puzzle` (`3x3`, `4x4`, `5x5`) để dựng Bảng xếp hạng |

### 4.2. Sơ đồ quan hệ cốt lõi (ERD tóm tắt)

```text
auth.users (1) ──── (1) profiles
                         │
   ┌─────────────────────┼──────────────────────┬─────────────────────┐
   ▼                     ▼                      ▼                     ▼
posts ──< post_comments  conversations          semesters ──< courses  transactions
  │         (self-ref)     ├──< conversation_members          │       budgets
  └──< post_likes          ├──< messages                     exams    savings_goals
                           ├──< group_polls               deadlines   group_funds ──< group_fund_entries
                           └──< call_sessions             documents ──< document_versions
                                                          flashcard_decks ──< flashcards
```

### 4.3. Chính sách Row-Level Security (RLS) & Storage Buckets
- **Dữ liệu cá nhân** (`schedule_events`, `semesters`, `courses`, `exams`, `deadlines`, `study_sessions`, `flashcard_decks`, `documents`, `transactions`, `budgets`, `savings_goals`, `recurring_transactions`, `notifications`, `search_history`, `saved_items`, `blocked_users`, `room_bookings`): chỉ chính chủ (`auth.uid() = user_id`) được đọc/ghi/xóa.
- **Dữ liệu nhóm** (`conversations`, `conversation_members`, `messages`, `group_polls`, `call_sessions`): chỉ thành viên thuộc phòng chat mới được đọc và tương tác.
- **Dữ liệu công khai / học đường** (`posts`, `communities`, `campus_events`, `campus_locations`, `study_rooms`, `lost_found_items`, `game_scores`, `quiz_questions`): người dùng đã đăng nhập (`authenticated`) được đọc; chỉ tác giả/người tạo được sửa hoặc xóa bản ghi của mình.
- **6 Supabase Storage Buckets:** `avatars`, `post-images`, `chat-media`, `documents`, `receipts`, `lost-found`.
- **Hàm RPC hỗ trợ:**
  - `public.delete_my_account()`: Xóa sạch dữ liệu và tài khoản người dùng đang đăng nhập (phục vụ màn hình `08.07`, bắt buộc theo Apple/Google Store checklist Tuần 12).
  - `public.seed_capgo_demo_for_current_user()`: Nạp 30+ dữ liệu mẫu tiếng Việt chuẩn VKU cho tài khoản demo hoặc tài khoản mới.

---

## 5. Hướng dẫn cài đặt môi trường nhanh (5–10 phút)

### 5.1. Cài Flutter SDK trên Windows (cho máy chưa có `flutter` trong PATH)
1. Tải **Flutter SDK (Windows stable zip)** từ https://docs.flutter.dev/get-started/install/windows và giải nén vào `C:\src\flutter` (tránh thư mục có khoảng trắng hoặc quyền Admin như `Program Files`).
2. Thêm `C:\src\flutter\bin` vào biến môi trường **Path** của Windows (Environment Variables → User variables → `Path` → Edit → New).
3. Mở terminal mới và kiểm tra:
   ```powershell
   flutter --version
   flutter doctor
   ```
4. Đảm bảo đã cài Android Studio + Android SDK + bật USB Debugging trên điện thoại Android thật (hoặc tạo 1 Android Emulator) để chạy app & demo bằng `scrcpy`.

### 5.2. Tạo dự án Supabase miễn phí (3 phút)
1. Truy cập https://supabase.com → đăng nhập bằng tài khoản **GitHub**.
2. Bấm **New Project** → đặt tên `capgo` → chọn region gần Việt Nam (`Singapore`) → nhập Database Password → bấm **Create new project**.
3. Sau khi project khởi tạo xong (~1–2 phút), vào mục **SQL Editor** ở thanh bên trái:
   - **Lần 1:** Mở file [schema.sql](file:///c:/DontTouchMe/Year_4_HK1/CrossPlatform/CapGo/supabase/schema.sql), copy toàn bộ dán vào SQL Editor và bấm **Run**.
   - **Lần 2:** Mở file [seed.sql](file:///c:/DontTouchMe/Year_4_HK1/CrossPlatform/CapGo/supabase/seed.sql), copy toàn bộ dán vào SQL Editor và bấm **Run**.
4. Vào **Project Settings → Data API / API Keys**, copy lại 2 thông số:
   - `SUPABASE_URL` (dạng `https://xxxx.supabase.co`)
   - `SUPABASE_ANON_KEY` (khóa `anon` / `publishable`)
5. Khi chạy Flutter, truyền qua `--dart-define` hoặc file `config/dev.json` (git-ignored) theo đúng chuẩn Tuần 12:
   ```powershell
   flutter run --dart-define-from-file=config/dev.json
   ```
6. *(Tùy chọn cho Phân hệ 01 tinh giản)*: Trong Supabase Dashboard → **Authentication → Providers → Email**, có thể tắt **Confirm email** nếu muốn sinh viên đăng ký xong vào thẳng app mà không cần mở hộp thư xác nhận link.
