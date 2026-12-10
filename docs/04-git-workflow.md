# Hướng dẫn làm việc nhóm Git & GitHub — Dự án CapGo (B3)

Tài liệu này giúp **3 thành viên** làm việc song song trong **4 ngày (10/12 – 14/12/2026)** mà **không bị ghi đè code, hạn chế tối đa merge conflict** và giữ lịch sử Git sạch sẽ phục vụ chấm điểm Capstone.

---

## 1. Chiến lược nhánh (Branching Strategy)

```text
main        ──●─────────────────────●──────────────● (Bản ổn định để demo & gắn tag v1.0.0)
               \                   /              /
develop         ●──●────●────●────●────●────●────●   (Nhánh tích hợp chung của cả nhóm)
                    \  /      \  /      \  /
feat/tv1-...         ●         │         │           (Thành viên 1)
feat/tv2-...                   ●         │           (Thành viên 2)
feat/tv3-...                             ●           (Thành viên 3)
```

- **`main`:** Chỉ chứa code đã chạy ổn định, vượt qua CI (`flutter analyze` + `flutter test`). **Tuyệt đối không code trực tiếp trên `main`.**
- **`develop`:** Nhánh gom code hằng ngày của 3 thành viên.
- **`feat/tv<1|2|3>-<ten-ngan>`:** Nhánh cá nhân của từng thành viên (ví dụ: `feat/tv2-gpa-pomodoro`, `feat/tv3-finance-ocr`).

---

## 2. Bản đồ sở hữu thư mục (Quy tắc chống Conflict 99%)

Mỗi thành viên chỉ sửa các file nằm trong phân hệ mình phụ trách:

| Thành viên | Luồng phụ trách | Thư mục sở hữu chính |
| :--- | :--- | :--- |
| **Thành viên 1 (Leader)** | Khung Core + Phân hệ 01, 02, 03, 04 | `lib/core/`, `lib/features/auth/`, `lib/features/feed/`, `lib/features/chat/`, `lib/features/community/` |
| **Thành viên 2** | Phân hệ 05 (Học tập, Lịch, GPA, Pomodoro, Flashcard, Quiz, PDF, Mindmap, OCR) | `lib/features/study/` + test trong `test/features/study/` |
| **Thành viên 3** | Phân hệ 06, 07, 08, 09 (Tài chính, OCR hóa đơn, Game XO/Puzzle, Hồ sơ, Cài đặt, Kiểm thử) | `lib/features/finance/`, `lib/features/games/`, `lib/features/profile/`, `lib/features/testing_states/` + test tương ứng |

**Quy tắc vàng với 3 file dùng chung** (`pubspec.yaml`, `lib/core/router/app_router.dart`, `lib/core/di/injection_container.dart`):
1. Không tự ý sửa đồng thời cả 3 người.
2. Khi làm màn hình mới, hãy export một hàm `...Routes` hoặc `...DiModule` nằm ngay trong thư mục feature của mình; cuối buổi Leader hoặc người trực tiếp ghép nhánh sẽ cắm vào `app_router.dart` / `injection_container.dart` trong 1 phút.

---

## 3. Lệnh Git hằng ngày (Copy – Paste chạy ngay)

### 3.1. Thiết lập lần đầu (chỉ làm 1 lần)
```powershell
git clone https://github.com/HuannLee/Capgo.git
cd CapGo
git checkout develop
flutter pub get
```
Tạo file `config/dev.json` ở máy cá nhân (file này đã nằm trong `.gitignore`, không đẩy lên Git) chứa `SUPABASE_URL` và `SUPABASE_ANON_KEY` do Leader gửi.

### 3.2. Bắt đầu một tính năng mới (Đầu buổi)
```powershell
git checkout develop
git pull origin develop
git checkout -b feat/tv2-gpa-calculator
```

### 3.3. Lưu tiến độ trong lúc code (Commit nhỏ, rõ ràng)
```powershell
git status
git add .
git commit -m "feat(study): implement GPA calculator and prediction screen"
```
**Quy ước đặt tên commit:**
- `feat(<module>): ...` — Thêm tính năng mới (vd: `feat(finance): add receipt OCR parser`)
- `fix(<module>): ...` — Sửa lỗi (vd: `fix(chat): handle empty message state`)
- `test(<module>): ...` — Thêm unit/widget test
- `docs: ...` — Cập nhật tài liệu

### 3.4. Đẩy code & Tạo Pull Request (Cuối buổi)
```powershell
# 1. Chạy kiểm tra bắt buộc giống GitHub Actions trước khi push
flutter analyze
flutter test

# 2. Kéo code mới nhất từ develop để xử lý conflict sớm trên máy mình
git fetch origin
git merge origin/develop

# 3. Đẩy nhánh của mình lên GitHub
git push -u origin feat/tv2-gpa-calculator
```
Sau đó lên GitHub → bấm **Compare & pull request** → chọn đích là **`develop`** (base: `develop`) → chờ tick xanh của CI → nhờ 1 bạn khác xem nhanh 2 phút và bấm **Squash and merge**.

---

## 4. Cách xử lý khi lỡ bị Merge Conflict (4 bước trong VS Code)

1. Mở file báo đỏ có dấu `<<<<<<< HEAD`, `=======`, `>>>>>>> origin/develop`.
2. Đọc kỹ 2 đoạn code (trên VS Code có nút bấm nhanh: *Accept Current* / *Accept Incoming* / *Accept Both*):
   - Với `app_router.dart` hoặc `injection_container.dart`, thường chọn **Accept Both** rồi xóa dòng thừa.
3. Lưu file, chạy lại `flutter analyze` để chắc chắn không lỗi cú pháp.
4. Hoàn tất merge:
   ```powershell
   git add .
   git commit -m "chore: resolve merge conflict with develop"
   git push
   ```

---

## 5. 5 Điều cấm kỵ khi làm việc nhóm trên GitHub

1. **KHÔNG** commit file bí mật: `.env`, `config/dev.json`, `*.jks`, `*.keystore`, `android/key.properties`, `*.p12`.
2. **KHÔNG** commit thư mục build nặng (`build/`, `.dart_tool/`, `.gradle/`) — phải kiểm tra `.gitignore`.
3. **KHÔNG** dùng `git push --force` lên `main` hoặc `develop`.
4. **KHÔNG** để 1 nhánh sống quá 24 giờ mới merge (càng để lâu càng dễ conflict trong sprint 4 ngày).
5. **KHÔNG** merge Pull Request khi CI (`flutter analyze` / `flutter test`) đang báo đỏ.

---

## 6. Nhịp độ Sprint 4 ngày (10/12 – 14/12/2026)

| Ngày | Mục tiêu chặng (Milestone) | Tần suất merge vào `develop` |
| :--- | :--- | :--- |
| **Ngày 1 (10/12)** | Chốt B3, B4: Dựng khung Clean Architecture, Design System, 5 Tab Nav, SQLite + Sync, Auth đơn giản, Supabase chạy được | Merge khung chuẩn vào `main` & `develop` |
| **Ngày 2 (11/12)** | Cả 3 thành viên code song song phần lõi: Luồng A (Feed + Chat), Luồng B (Lịch + TKB + GPA), Luồng C (Thu chi + Ngân sách + Game XO) | Push & PR 2 lần/ngày (trưa + tối) |
| **Ngày 3 (12/12)** | Hoàn tất phần nâng cao: Video Call, Cộng đồng/QR/Bản đồ, Pomodoro/Flashcard/PDF/Mindmap/OCR, Quỹ nhóm/Hóa đơn OCR, Cài đặt Dark Mode/Đa ngôn ngữ | Push & PR 2 lần/ngày + chạy tích hợp trên điện thoại thật |
| **Ngày 4 (13–14/12)** | B6: Viết Unit/Widget/Maestro test, seed 30+ dữ liệu mẫu tiếng Việt, test Airplane Mode Offline Sync, build Signed Release APK, quay video & slide bảo vệ | Merge `develop` → `main`, gắn tag `v1.0.0` |
