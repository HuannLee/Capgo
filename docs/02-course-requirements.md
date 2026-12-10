# Yêu cầu môn học & Tiêu chí chấm điểm Capstone (B2)

## 1. Thông tin môn học & Nguồn phân tích

- **Môn học:** Cross-Platform Mobile App Development
- **Giảng viên:** TS. Nguyễn Thanh Tuấn — Khoa Khoa học Máy tính, Đại học CNTT & TT Việt – Hàn (VKU)
- **Nguồn tài liệu đã phân tích:** Toàn bộ 13 bộ slide bài giảng (`Week-01-Overview.pdf` → `Week-13-Capstone-Defense.pdf`) tại `C:\DontTouchMe\Year_4_HK1\CrossPlatform\Slide`.

---

## 2. Thang điểm chấm Bảo vệ Đồ án (Final Defense Rubric — 100%)

Theo `Week-12-Release-Ops.pdf` (trang 57) và `Week-13-Capstone-Defense.pdf` (trang 3), Hội đồng chấm đồ án trên thang 10.0 theo **5 tiêu chí bắt buộc**:

| Tiêu chí | Tỷ trọng | Yêu cầu đạt mức Production Ready (8–10 điểm) |
| :--- | :---: | :--- |
| **1. Practical Impact & Polish** | **30%** | Giải quyết bài toán thực tế, luồng người dùng hoàn chỉnh, **Zero Crashes** khi demo trực tiếp trên máy thật, có sẵn **20+ dữ liệu mẫu tiếng Việt** và **tài khoản demo** |
| **2. Clean Architecture & Code** | **25%** | Cấu trúc **Feature-First** bắt buộc; tách nghiêm ngặt **3 lớp** (`domain` / `data` / `presentation`, tuyệt đối không import UI/HTTP/SQL vào `domain/`); State Management chuẩn (Riverpod/Provider hoặc Zustand); DI (`GetIt`/Riverpod); Functional Error Handling (`Either<Failure, T>`); bộ Test tự động (Unit + Widget + Maestro E2E) |
| **3. On-Device AI & Offline Sync** | **20%** | Pipeline AI chạy trực tiếp trên thiết bị (Google ML Kit OCR v2 / Barcode / TFLite) có **Frame Throttling** + **Heuristic Regex** + **Human-in-the-Loop Review** + đo **Latency (ms)**; Offline-First Local DB (SQLite/Isar hoặc WatermelonDB) + Sync Queue & Conflict Resolution (**Last-Write-Wins**) + Supabase RLS |
| **4. Mobile UI/UX & 60fps** | **15%** | Chuẩn Material 3 / Apple HIG, **Dark Mode**, chuyển cảnh mượt 60fps, loading skeletons, empty states, `CustomPainter` cho biểu đồ, `GoRouter` (`ShellRoute`) |
| **5. Oral Defense & Live Q&A** | **10%** | Trình bày 12–15 phút, live demo trên điện thoại thật qua `scrcpy`/QuickTime (có demo bật Airplane Mode + quét OCR thực tế), mọi thành viên đều hiểu kiến trúc để trả lời code audit |

---

## 3. Bản đồ lồng ghép kiến thức bài giảng vào các phân hệ CapGo

### 3.1. Kiến trúc & Clean Code (Tuần 1, 8, 9)
- **Cấu trúc thư mục chuẩn VKU Capstone (Feature-First + 3-Layer Isolation):**
  ```text
  lib/
  ├── core/ (theme, router, di, errors, network, database, utils)
  └── features/
      └── <module_name>/
          ├── domain/       # Entities (Equatable), UseCases (Callable), Repository Interfaces (ZERO Flutter/HTTP/DB imports)
          ├── data/         # Models (fromJson/toJson/fromEntity), Remote & Local DataSources, RepositoryImpl
          └── presentation/ # Screens, Widgets, Notifiers / ViewModels
  ```
- **Tách Entity & Model:** `Entity` nằm ở `domain/entities/` (pure Dart); `Model` nằm ở `data/models/` (chịu trách nhiệm serialize JSON / SQL row).
- **Functional Error Handling:** Dùng `Either<Failure, T>` (`fpdart`) với các lớp `ServerFailure`, `CacheFailure`, `ValidationFailure` thay cho `try/catch` rải rác trong UI; UI dùng `.fold()` xử lý đủ 2 nhánh lỗi/thành công.
- **Dependency Injection:** Gom toàn bộ đăng ký vào `injection_container.dart` với `GetIt` (`registerLazySingleton` cho Repository/UseCase/DataSource, `registerFactory` cho Notifier/ViewModel) hoặc Riverpod providers có thể mock khi test.
- **Declarative Routing (`GoRouter`):** Dùng `ShellRoute` cho 5 tab Bottom Navigation (`Home`, `Chat`, `Tiện ích`, `Giải trí`, `Menu`) và deep-link trực tiếp từ màn hình Thông báo (`02.06`) tới Deadline, Tin nhắn, Bài viết, Lời mời kết bạn, Tài liệu, Điểm số.

### 3.2. Backend, Bảo mật & Offline-First Sync (Tuần 10)
- **Backend-as-a-Service:** **Supabase (PostgreSQL)** kết hợp **Row-Level Security (RLS)** bảo vệ dữ liệu từng người dùng theo chính sách `auth.uid() = user_id` (và chính sách nhóm theo `group_members`).
- **Offline-First Repository Pattern (Single Source of Truth):**
  - Lưu trữ cục bộ bằng **SQLite** (`sqflite`/`drift`) hoặc **Isar** (hoặc `WatermelonDB` nếu dùng React Native).
  - Repository kiểm tra `NetworkInfo` → ưu tiên đọc/ghi local DB tức thì, đồng thời đẩy các thay đổi khi offline vào bảng `sync_queue`.
  - Khi có mạng trở lại, tự động đồng bộ hai chiều và giải quyết xung đột theo chiến lược **Last-Write-Wins (LWW)** dựa trên `updated_at`.
- **Bảo mật thiết bị:** Lưu JWT/session token bằng `flutter_secure_storage` (Keychain iOS / EncryptedSharedPreferences Keystore Android); tuyệt đối không commit `.jks`, `.p12`, `key.properties` hoặc secret keys lên Git.
- **Kịch bản demo ăn điểm khi bảo vệ:** Bật **Airplane Mode** ngay trên điện thoại thật → tạo giao dịch chi tiêu / sự kiện lịch / ghi chú → tắt Airplane Mode → chứng minh dữ liệu tự đồng bộ lên Supabase.

### 3.3. On-Device AI — Edge ML Pipeline (Tuần 11)
Tích hợp trực tiếp vào **3 tính năng có sẵn trong Figma CapGo** theo đúng pipeline chuẩn của Tuần 11:
1. **Phân hệ 05 — Quét & Nhận dạng chữ OCR (`05.43`):**
   - Dùng `google_mlkit_text_recognition` + `camera` (xử lý `InputImageRotation` từ `sensorOrientation`, giải phóng `_recognizer.close()` và `_cameraController.dispose()` để tránh rò rỉ bộ nhớ C++ native).
   - Áp dụng **Frame Throttling** (`400ms` / `2.5 FPS`) + khóa đồng thời `_isProcessing` cho live viewfinder.
   - Đẩy kết quả vào **Human-in-the-Loop Review Sheet** cho sinh viên chỉnh sửa trước khi lưu vào thư viện tài liệu / xuất PDF, đồng thời ghi nhận **thời gian suy luận (ms)** phục vụ bảng benchmark trong báo cáo.
2. **Phân hệ 06 — Thêm giao dịch từ ảnh hóa đơn (`06.02`):**
   - Khớp 100% Case Study trọng tâm của Tuần 11 (*Receipt Scanner*): Chụp/chọn ảnh hóa đơn → chạy ML Kit OCR v2 → chạy **Heuristic Regex Parser** trích xuất tự động số tiền VND (`150.000 đ`), ngày giao dịch (`DD/MM/YYYY`), tên cửa hàng → đổ vào form xem lại (`Review Sheet`) để người dùng xác nhận rồi lưu vào SQLite/Supabase.
3. **Phân hệ 04 — Vé sự kiện QR Code (`04.08`):**
   - Dùng `google_mlkit_barcode_scanning` để quét & kiểm tra mã vé điện tử QR Code tại màn hình sự kiện.

### 3.4. UI/UX 60fps & Tuân thủ Chuẩn Phát hành Store (Tuần 2, 7, 8, 12)
- **Biểu đồ bằng `CustomPainter`:** Tự vẽ biểu đồ Donut phân loại chi tiêu (`06.01`) và biểu đồ đường/cột tiến độ GPA (`05.20`) đạt hiệu năng 60fps đúng kỹ thuật Tuần 8.
- **Trạng thái giao diện chuẩn:** Hỗ trợ **Dark Mode** (`08.13`), hiệu ứng **Loading Skeletons**, **Empty States** (`09.05`), `SafeArea`, `const` widget optimization và tách tính toán nặng ra `Isolate.run()`.
- **Tuân thủ App Store & Google Play (Tuần 12):**
  - **Bổ sung bắt buộc:** Thêm nút **"Xóa tài khoản & toàn bộ dữ liệu"** kèm hộp thoại xác nhận trong `08.07 - Quản lý tài khoản & Bảo mật` (đạt Apple Guideline 5.1.1(v) & Google Play Data Safety).
  - Mô tả rõ mục đích xin quyền Camera / Thư viện ảnh / Thông báo trong `AndroidManifest.xml` và `Info.plist`.
  - Tạo sẵn **tài khoản demo có 20+ dữ liệu mẫu tiếng Việt** (`demo@vku.udn.vn`) và đảm bảo không còn `Lorem ipsum` hay `TODO` trên UI.

### 3.5. Testing, CI/CD & Release Engineering (Tuần 9, 12)
- **Testing Pyramid:**
  - **Unit Tests (`mocktail`, AAA pattern):** Test các logic cốt lõi (`ReceiptParser` regex VND/date, tính & dự báo `GPA`, phát hiện trùng TKB, `Repository` online/offline fallback).
  - **Widget Tests (`flutter_test`):** Test trạng thái Loading / Loaded / Error / Empty & thao tác người dùng trên các màn hình chính.
  - **E2E Flows (Maestro):** Tạo thư mục `.maestro/` với 1–2 flow YAML chuẩn (`login_and_home_flow.yaml`, `scan_receipt_flow.yaml`).
- **CI/CD & Observability:**
  - Thiết lập `.github/workflows/ci-quality-gate.yml` chạy tự động `flutter pub get`, `flutter analyze`, `flutter test` trên mỗi Pull Request vào `main`/`develop`.
  - Tạo `android/fastlane/Fastfile` và cấu hình flavor/môi trường qua `--dart-define`.
  - Gắn Global Error Handler (`runZonedGuarded`, `FlutterError.onError`, `PlatformDispatcher.instance.onError`) trong `main.dart` (và Scrubbing PII).
  - Build bản **Signed Release APK** (`flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/app/outputs/symbols`) — không bao giờ demo bằng file Debug APK.

---

## 4. Danh sách 5 sản phẩm nộp Bảo vệ Cuối kỳ (Milestone 4 Dossier)

Theo `Week-12-Release-Ops.pdf` (trang 56), nhóm cần chuẩn bị đủ 5 đầu mục khi bảo vệ:
1. **Báo cáo cuối kỳ (PDF):** 25–40 trang (Chương 1–6 theo mẫu Report 4).
2. **Slide bảo vệ (PDF):** 10–12 slide (trình bày trong 12–15 phút).
3. **Signed Release Binary:** File `.apk` / `.aab` ký số production đính kèm trên GitHub Releases (`v1.0.0`).
4. **Clean GitHub Repository:** Full source code, `.github/workflows` CI YAML, `Fastfile`, và `README.md`.
5. **Video demo trên thiết bị thật:** 3–5 phút 1080p quay trên điện thoại thật (không quay emulator) làm phương án dự phòng khi live demo.

---

## 5. Đề xuất Tech Stack sơ bộ cho Bước 3

Khuyến nghị nhóm chọn **Flutter (Dart) + Supabase (PostgreSQL + RLS) + SQLite Offline-First (`sqflite` / `drift`) + Riverpod/Provider + GoRouter + GetIt + Google ML Kit**, vì:
- Hơn **90% code mẫu chuẩn và rubric kỹ thuật** trong slide Tuần 7–12 của giảng viên viết trực tiếp trên Flutter (`GetIt`, `fpdart`, `mocktail`, `GoRouter`, `CustomPainter`, `google_mlkit_text_recognition`, `flutter_test`).
- Phù hợp tốc độ dựng **9 phân hệ trong 4 ngày** với một bộ UI đồng nhất theo mood **"Paper & Coffee"** từ Figma CapGo.
