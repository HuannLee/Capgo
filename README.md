# CapGo — Student Super-App (VKU Cross-Platform & UX/UI Capstone)

Ứng dụng di động đa nền tảng hỗ trợ **học tập, kết nối cộng đồng, quản lý tài chính và giải trí** dành cho sinh viên đại học (ngữ cảnh sinh viên VKU), thiết kế theo mood **Paper & Coffee** trên Figma và xây dựng bằng **Flutter + Supabase + SQLite Offline-First + On-Device AI (Google ML Kit)**.

---

## 1. Tài liệu dự án

- **Bản Markdown (dành cho VS Code / AI Coding Agents):**
  - [Đặc tả chức năng 9 phân hệ & Design System Figma (B1)](docs/01-feature-spec.md)
  - [Yêu cầu môn học & Rubric chấm điểm Capstone (B2)](docs/02-course-requirements.md)
  - [Kiến trúc Clean Architecture, Tech Stack & Thiết kế 44 bảng DB (B3)](docs/03-architecture-and-db.md)
  - [Hướng dẫn làm việc nhóm Git & GitHub cho 3 thành viên (B3)](docs/04-git-workflow.md)
  - [Bảng chia Task chi tiết 3 thành viên — Sprint 4 ngày (B4)](docs/05-task-breakdown.md)
- **Bản Microsoft Word (`.docx` — dành cho thành viên đọc nhanh trên máy/điện thoại):** Nằm trong thư mục [`docs/word/`](docs/word/) (có cả bản gộp `CapGo-Toan-Bo-Tai-Lieu.docx`). Sau khi sửa `.md`, chạy `python scripts/export_docs_to_word.py` để đồng bộ lại bản Word.
- **Database Scripts (PostgreSQL + RLS + Seed tiếng Việt):** [`supabase/schema.sql`](supabase/schema.sql) và [`supabase/seed.sql`](supabase/seed.sql).

---

## 2. Kiến trúc & Điểm nhấn kỹ thuật (Bám sát Rubric Capstone)

- **Clean Architecture 3 lớp (`Feature-First`):** `domain/` (pure Dart, `Either<Failure, T>`) → `data/` (SQLite + Supabase + `SyncEngine` Last-Write-Wins) → `presentation/` (Riverpod + `GoRouter` `ShellRoute` + `GetIt`).
- **Offline-First Resilience:** Mọi dữ liệu học tập/tài chính hoạt động tức thì trên `sqflite` ngay cả khi bật **Airplane Mode**, tự đẩy qua `local_sync_queue` lên Supabase khi có mạng.
- **On-Device AI (Edge ML):** Google ML Kit OCR v2 (`Frame Throttling 400ms` + `Heuristic Regex Parser` hóa đơn VND + Review Sheet + đo `latencyMs`) và ML Kit Barcode cho vé QR sự kiện.
- **UI/UX Fidelity:** Bám sát bản Figma `Backup Main 4 - UpgradedPrototype` (Light & Dark Mode, font `Inter`, biểu đồ `CustomPainter` 60fps).

---

## 3. Hướng dẫn chạy dự án

```powershell
# 1. Tải packages
flutter pub get

# 2. Tạo file cấu hình Supabase từ mẫu (không commit config/dev.json)
copy config\dev.example.json config\dev.json

# 3. Chạy app trên điện thoại thật hoặc emulator
flutter run --dart-define-from-file=config/dev.json

# 4. Chạy kiểm tra chất lượng code & test
flutter analyze
flutter test
```

> **Tài khoản demo Offline/Online:** `demo@vku.udn.vn` / `VkuCapstone2026!`
