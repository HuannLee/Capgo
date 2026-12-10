# Đặc tả chức năng ứng dụng CapGo (B1)

## 1. Thông tin dự án & Ràng buộc

| Hạng mục | Chi tiết |
| :--- | :--- |
| **Tên ứng dụng** | **CapGo** — Super-App hỗ trợ học tập, kết nối & đời sống sinh viên (ngữ cảnh sinh viên VKU) |
| **Figma nguồn** | [75-Frames-Giữa-Kỳ · Backup Main 4 - UpgradedPrototype](https://www.figma.com/design/amjTK0m449ITRSjjh3mqCV/75-Frames-Gi%E1%BB%AFa-K%E1%BB%B3?node-id=422-7795) |
| **Đội ngũ** | 3 thành viên |
| **Tiến độ** | 4 ngày (10/12/2026 – 14/12/2026) |
| **Phạm vi triển khai** | Đầy đủ **9 phân hệ**, chạy thật **100%** (dữ liệu thật, logic thật, lưu trữ DB thật). Riêng **Phân hệ 01 được tinh giản** để tập trung nguồn lực vào các tính năng cốt lõi. |

---

## 2. Ngôn ngữ thiết kế (Design System — Mood "Paper & Coffee")

- **Viewport thiết kế chuẩn:** `390 × 844`
- **Thanh điều hướng chính (Bottom Navigation — 5 tab):**
  - `Home` (Trang chủ & Bảng tin)
  - `Chat` (Nhắn tin, Cuộc gọi & Bạn bè)
  - `Tiện ích` (Học tập & Tài chính)
  - `Giải trí` (Trung tâm giải trí & Minigame)
  - `Menu` (Hồ sơ, Lối tắt & Cài đặt hệ thống)
- **Bảng màu chính (trích xuất từ Figma):**

| Vai trò | Mã màu | Mô tả |
| :--- | :--- | :--- |
| **Nền chính / Giấy kem** | `#FFFDFA`, `#F4E8DB`, `#F3ECE1`, `#E9DFD3` | Nền màn hình, khung thẻ phụ, vùng nhập liệu dịu mắt |
| **Chữ chính (Espresso)** | `#302A24` | Tiêu đề, nội dung chính, icon chính |
| **Chữ phụ** | `#7F756A` | Nhãn phụ, mô tả, timestamp, placeholder |
| **Màu nhấn (Caramel)** | `#A77751` | Nút hành động chính (CTA), badge nổi bật, tab đang chọn |
| **Nhấn phụ / Tích cực** | `#E6ECDE` | Trạng thái hoàn thành, thẻ xác nhận nhẹ |
| **Trắng thuần / Card** | `#FFFFFF` | Thẻ nội dung nổi, hộp thoại, input nền sáng |

- **Typography & Iconography:** Font `Inter` (`Regular`, `Bold`), icon nét mảnh đồng nhất toàn app.

> [!IMPORTANT]
> ### Lưu ý bắt buộc về UI/UX (Đồ án song song học phần UX/UI)
> - Giao diện code thực tế **phải bám sát tối đa thiết kế Figma** (`Backup Main 4 - UpgradedPrototype`), giữ nguyên mood **"Paper & Coffee"**, bảng màu (`#FFFDFA`, `#FFFFFF`, `#F4E8DB`, `#F3ECE1`, `#E9DFD3`, `#302A24`, `#7F756A`, `#A77751`, `#7D8E68`, `#B67E68`), font chữ `Inter`, bo góc tiêu chuẩn (`12px` cho input/nút, `16px` cho thẻ card), icon nét mảnh, cấu trúc bố cục và câu chữ (wording) tiếng Việt trên Figma.
> - **Không tự ý đổi tone màu, bỏ bớt thành phần hoặc tự chế layout lệch Figma**; chỉ điều chỉnh tối thiểu khi thật sự cần thiết để xử lý kỹ thuật (ví dụ: bàn phím che ô nhập liệu, tràn chữ trên màn hình nhỏ, hỗ trợ Dark Mode ở `08.13`).

---

## 3. Đặc tả chi tiết 9 phân hệ chức năng

### Phân hệ 01 — Khởi động & Xác thực *(ĐÃ TINH GIẢN)*

Mục tiêu: Giữ luồng vào app nhanh gọn, thực tế và đủ nghiệp vụ tài khoản sinh viên, loại bỏ các bước xác minh rườm rà.

- **Giữ lại & triển khai thật:**
  - **Đăng nhập (`01.01`):** Nhập Email, Mật khẩu, tùy chọn *Ghi nhớ đăng nhập*, chuyển sang Quên mật khẩu hoặc Đăng ký.
  - **Đăng ký tài khoản (`01.02`):** Nhập Họ và tên, Mã sinh viên, Lớp, Trường, Email, Mật khẩu (tối thiểu 8 ký tự), đồng ý Điều khoản & Chính sách riêng tư.
  - **Quên & Đặt lại mật khẩu cơ bản (`01.04` / `01.05` tinh giản):** Tìm tài khoản qua Email/MSV, kiểm tra điều kiện mật khẩu mới (độ dài, ký tự, trùng khớp) và cập nhật mật khẩu.
- **Loại bỏ so với Figma gốc:**
  - Không làm luồng xác thực OTP 6 chữ số qua email kèm đếm ngược phức tạp (`01.03`).
  - Không làm xác minh thẻ sinh viên VKU bằng chụp 2 mặt thẻ (`01.06`).
  - Không làm quản lý bộ 10 mã khôi phục dùng 1 lần (`01.07`) và danh sách quản lý thiết bị/phiên đăng nhập đa nền tảng (`01.08`).

---

### Phân hệ 02 — Trang chủ & Bảng tin

- **Bảng tin trang chủ (`02.01`):**
  - Lời chào cá nhân hóa theo buổi/tên người dùng, ô tạo bài viết nhanh.
  - Thẻ lối tắt truy cập nhanh nhóm chat gần nhất và lịch hẹn sắp tới.
  - Bộ lọc bảng tin: **Tất cả / Bạn bè / Nhóm**.
  - Danh sách bài viết hỗ trợ thích (like), xem/mở bình luận, menu tùy chọn (`···`).
- **Tạo bài viết mới & Xác nhận (`02.02`, `02.02a`):**
  - Soạn nội dung, gắn hashtag, đính kèm ảnh từ thiết bị, chọn chủ đề bài viết, chọn quyền xem (Bạn bè trong lớp / Công khai / Nhóm).
  - Hiển thị trạng thái xác nhận đăng bài thành công và quay về bảng tin.
- **Bình luận bài viết (`02.03`):**
  - Xem chi tiết bài viết, tổng lượt thích/bình luận.
  - Danh sách bình luận lồng nhau (trả lời bình luận, thả tim từng bình luận) và thanh nhập bình luận mới.
- **Tìm kiếm & Bộ lọc (`02.04`, `02.05`):**
  - Tìm kiếm toàn app theo người dùng, bài viết, tài liệu.
  - Lưu & xóa lịch sử tìm kiếm gần đây; gợi ý người liên hệ gần đây.
  - Bộ lọc tìm kiếm nâng cao (ví dụ: chỉ trong lớp của tôi, ưu tiên nội dung cùng lớp).
- **Thông báo hoạt động (`02.06`):**
  - Lọc **Tất cả / Chưa đọc / Đã đọc**, phân nhóm theo thời gian (Hôm nay / Hôm qua).
  - Điều hướng trực tiếp (deep-link) tới màn hình đích tương ứng: Deadline, Tin nhắn, Bài viết, Lời mời kết bạn, Tài liệu nhóm, Điểm số mới cập nhật.

---

### Phân hệ 03 — Nhắn tin, Cuộc gọi & Bạn bè

- **Nhắn tin 1-1 & Tìm kiếm (`03.01` – `03.06a`):**
  - Danh sách cuộc trò chuyện: lọc **Tất cả / Chưa đọc / Nhóm**, thanh bạn bè đang hoạt động, badge đếm tin chưa đọc.
  - Tìm kiếm tin nhắn (phân tách kết quả theo *Người dùng* và *Nội dung tin nhắn*), tạo cuộc trò chuyện mới.
  - Phòng chat 1-1: gửi tin nhắn văn bản, thả tim tin nhắn, trạng thái *Đã xem*, chọn nhiều ảnh từ album + xem trước và nhập chú thích trước khi gửi.
- **Gọi video nhóm (`03.07` – `03.12`):**
  - Luồng gọi video thời gian thực: Đang đổ chuông (bật/tắt Mic & Camera trước khi kết nối) → Cuộc gọi đến (Tham gia / Từ chối / Trả lời bằng tin nhắn) → Phòng gọi lưới nhiều người (hiển thị người đang nói, Mic, Camera, Đổi camera, Rời cuộc gọi).
  - Xem danh sách người tham gia trong cuộc gọi & mời thêm bạn bè đang hoạt động.
  - Màn hình kết thúc cuộc gọi: hiển thị thời lượng, số người tham gia, đánh giá chất lượng bằng sao, gọi lại hoặc về nhóm chat.
- **Chat nhóm & Quản trị nhóm (`03.13` – `03.22`, `03.27`):**
  - Tạo nhóm mới (tên nhóm, tìm & chọn thành viên); Phòng chat nhóm (ghim tin nhắn, gửi file PDF/tài liệu, trạng thái *đang nhập…*, số người đã xem).
  - Thông tin nhóm & Kho nội dung đã chia sẻ (tab **Ảnh / Tài liệu / Liên kết** phân theo tháng).
  - Quản trị & Phân quyền nhóm: duyệt yêu cầu tham gia, phân 3 vai trò (**Quản trị viên / Điều phối viên / Thành viên**), màn hình Ma trận phân quyền chi tiết (đăng tin, tạo bình chọn, mời thành viên, ghim, xóa, đổi vai trò, duyệt thành viên).
  - Công cụ nhóm: **Bình chọn nhóm** (tạo phương án, chọn nhiều, ẩn danh, hẹn giờ kết thúc, nhắc nhóm, xem % kết quả), **Bảng thông tin ghim** (lọc Tất cả / Quyết định / Tài liệu, hạn gần nhất), **Tin nhắn hẹn giờ** (lên lịch gửi tự động, chỉnh sửa / gửi ngay / hủy).
- **Mạng lưới Bạn bè (`03.23` – `03.26`):**
  - Khám phá bạn học: lọc **Cùng trường / Cùng ngành / Cùng môn**, hiển thị số bạn chung và môn học chung.
  - Lời mời kết bạn: tab **Đã nhận** (Chấp nhận / Từ chối) và **Đã gửi** (Thu hồi).
  - Hồ sơ bạn học: xem thống kê (bài viết, bạn chung, cộng đồng), kết bạn, nhắn tin, danh sách bài viết của bạn học.
  - Quản lý danh sách bạn bè & phân loại vào các **Nhóm riêng** (lớp, nhóm học, bạn thân, CLB).

---

### Phân hệ 04 — Cộng đồng & Đời sống học đường

- **Cộng đồng & CLB (`04.01` – `04.04a`):**
  - Khám phá cộng đồng theo tab **Dành cho bạn / Học thuật / Sở thích**, tùy chỉnh chủ đề quan tâm.
  - Trang chi tiết cộng đồng: tab **Bảng tin / Hoạt động / Giới thiệu**, bài viết ghim của quản trị viên, hoạt động sắp tới, danh sách thảo luận.
  - Đăng ký tham gia cộng đồng có xét duyệt (nhập mục tiêu học tập, kinh nghiệm, chọn vai trò *Thành viên học tập* hoặc *Người chia sẻ*) + thông báo đã gửi yêu cầu.
  - Báo cáo nội dung vi phạm (chọn lý do Spam / Quấy rối / Gian lận học thuật, mô tả, thêm bằng chứng, ẩn bài viết) + xác nhận đã ghi nhận.
- **Sự kiện trường (`04.05` – `04.08`):**
  - Khám phá sự kiện (tìm kiếm, lọc *Dành cho bạn / Sắp diễn ra / Miễn phí*).
  - Chi tiết sự kiện (chủ đề, thời gian, địa điểm, diễn giả, quyền lợi nhận được).
  - Đăng ký sự kiện (chọn loại vé Sinh viên / Khách mời) và cấp **Vé điện tử QR Code** có thể lưu về thiết bị.
- **Tiện ích khuôn viên (`04.09` – `04.12`):**
  - **Bản đồ khuôn viên trường:** Tìm tòa nhà/phòng học, lọc *Khu học tập / Dịch vụ / Bãi xe*, xem thông tin địa điểm gần đây và giờ hoạt động.
  - **Đặt phòng tự học & thảo luận:** Chọn ngày, xem danh sách phòng trống (sức chứa, thiết bị, khung giờ), chọn phòng và xác nhận đặt chỗ.
  - **Đồ thất lạc:** Danh sách tin đăng (lọc *Tất cả / Đồ bị mất / Đồ tìm thấy*), tìm kiếm, liên hệ người đăng, form đăng tin kèm ảnh và địa điểm.

---

### Phân hệ 05 — Học tập, Công cụ & Điểm số

- **Tổng quan tiện ích học tập (`05.01`):**
  - Dashboard tổng hợp trong ngày (số lịch hẹn hôm nay, deadline gần, GPA tích lũy hiện tại & mục tiêu) và lối tắt vào Lịch học, Deadline, Điểm số, Tài chính.
- **Lịch biểu cá nhân (`05.02` – `05.10`):**
  - Chế độ xem **Ngày / Tuần / Tháng**.
  - Thêm sự kiện 2 bước: tiêu đề, ghi chú, biểu tượng, màu sắc, ngày/giờ, nhắc trước, tùy chọn **lặp lại** (10 chế độ: Không, Hằng ngày, Ngày thường, Cuối tuần, Hằng tuần, Hai tuần một lần, Hằng tháng, Mỗi 3 tháng, Mỗi 6 tháng, Hằng năm).
  - Xem chi tiết, chỉnh sửa và hộp thoại xác nhận xóa sự kiện.
- **Kế hoạch học kỳ, Xếp TKB & Lịch thi (`05.11` – `05.14`):**
  - Kế hoạch học kỳ: chọn học kỳ, theo dõi tín chỉ dự kiến / đã tích lũy, danh sách môn học, thêm môn mới.
  - Xếp thời khóa biểu: chọn lớp học phần, **phát hiện & cảnh báo trùng lịch tự động**, hiển thị lưới thời khóa biểu dự kiến theo tuần.
  - Lịch thi học kỳ: danh sách kỳ thi sắp tới kèm đếm ngược ngày thi & tiến độ ôn tập; **Hồ sơ kỳ thi** (phòng thi, SBD, thời lượng, tỷ trọng điểm, hình thức thi, phạm vi các chủ đề ôn tập, checklist chuẩn bị).
- **Deadline, Bài tập & Môn học (`05.15` – `05.19`):**
  - Tổng quan deadline theo tuần và Danh sách tất cả Deadline (tìm kiếm, lọc 4 trạng thái: *Chưa làm / Đang làm / Đã nộp / Quá hạn*).
  - Chi tiết Deadline: xem yêu cầu bài tập, tải tài liệu giảng viên, đính kèm file và **nộp bài** (+ xác nhận nộp bài).
  - Danh sách môn đang học (% hoàn thành) và trang tài liệu/bài tập theo môn (**Syllabus, Slide, Reference, Link Meet**, danh sách bài tập).
- **Điểm số & GPA (`05.20` – `05.28`):**
  - Tổng quan GPA tích lũy, biểu đồ tiến độ qua các học kỳ, thiết lập mục tiêu GPA và theo dõi lịch sử biến động GPA.
  - **Dự đoán GPA kỳ tới (`05.21`, `05.21a`):** Nhập GPA mục tiêu & số tín chỉ còn lại để tính mức điểm trung bình kỳ tới cần đạt.
  - Bảng điểm theo từng học kỳ và Chi tiết thành phần điểm của môn (Chuyên cần, Bài tập lớn, Giữa kỳ, Cuối kỳ; quy đổi điểm chữ & thang 4).
  - Chỉnh sửa điểm thành phần và tùy chỉnh **trọng số điểm** (kiểm tra tổng trọng số phải bằng 100%).
- **Tự học, Pomodoro, Flashcard & Quiz (`05.29` – `05.36a`):**
  - Tổng quan tự học: tổng giờ học tuần, chuỗi ngày học (streak), biểu đồ nhịp học theo ngày, mục tiêu ưu tiên.
  - Lập kế hoạch ôn tập kỳ thi: chọn kỳ thi, thời gian mỗi ngày, các ngày học trong tuần để tự phân bổ chủ đề ôn tập.
  - **Đồng hồ Pomodoro (`05.31`, `05.31a`):** Chế độ *Tập trung / Nghỉ ngắn / Nghỉ dài*, tạm dừng/tiếp tục/kết thúc, chặn thông báo trong phiên, âm thanh nền (tiếng mưa nhẹ) và **Báo cáo tập trung** theo tuần/tháng (`05.32`).
  - **Flashcard thông minh (`05.33` – `05.35a`):** Thư viện bộ thẻ (số thẻ đến hạn ôn, chuỗi ghi nhớ, % ghi nhớ), biên tập thẻ (mặt trước, mặt sau, gắn nhãn, độ khó), ôn tập Spaced Repetition (lật thẻ + tự đánh giá *Khó / Tạm ổn / Đã nhớ*).
  - **Bài kiểm tra trắc nghiệm nhanh (`05.36`, `05.36a`):** Quiz có đếm ngược thời gian, chọn đáp án và hiển thị giải thích chi tiết.
- **Tài liệu học tập & Công cụ ghi chú (`05.37` – `05.45`):**
  - Thư viện tài liệu (tìm kiếm, lọc *Tất cả / Đã lưu / Chia sẻ*) và Tải tài liệu lên (PDF, DOCX, PPTX, JPG, PNG ≤ 50 MB; gắn môn học, thư mục, quyền truy cập *Riêng tư / Bạn bè / Lớp học*).
  - **Trình đọc PDF** (hiển thị tiến độ đọc, dấu trang) và **Ghi chú trực tiếp trên PDF** (bút nhớ, gạch chân, ghi chú gắn theo số trang).
  - **Trình soạn thảo ghi chú** (định dạng đậm, nghiêng, danh sách, liên kết, tự động lưu, gắn nhãn).
  - **Sơ đồ tư duy — Mindmap (`05.42`):** Tạo nhánh kiến thức, thêm chủ đề, thêm liên kết, điều chỉnh bố cục.
  - **Quét & Nhận dạng chữ — OCR (`05.43`):** Chụp trang tài liệu bằng camera, trích xuất văn bản, chỉnh sửa, sao chép, xuất PDF, lưu vào thư viện.
  - **Lịch sử phiên bản tài liệu (`05.44`):** Theo dõi lịch sử các lần chỉnh sửa và khôi phục phiên bản cũ.

---

### Phân hệ 06 — Quản lý tài chính sinh viên

- **Thu chi cá nhân (`06.01` – `06.07`, `06.02a`):**
  - Tổng quan tài chính: số dư hiện tại, tổng thu, tổng chi, biểu đồ phân loại chi tiêu theo tháng.
  - Thêm / Sửa / Xóa giao dịch Thu hoặc Chi: số tiền, 8 danh mục (*Ăn uống, Nhà trọ, Học phí, Giải trí, Di chuyển, Mua sắm, Sức khỏe, Khác*), ngày giao dịch, ghi chú, **đính kèm ảnh hóa đơn**.
  - Lịch sử giao dịch: tìm kiếm theo ghi chú/số tiền, lọc theo *Tất cả / Thu / Chi* và theo danh mục.
- **Ngân sách & Báo cáo (`06.08` – `06.10`):**
  - Thiết lập hạn mức chi tiêu theo tháng cho từng danh mục, hiển thị % đã dùng và cảnh báo khi gần chạm (vd 80%) hoặc vượt hạn mức.
  - Báo cáo phân tích thu chi theo **Tuần / Tháng / Học kỳ** (biểu đồ xu hướng, so sánh với kỳ trước, tỷ trọng theo danh mục).
- **Tiết kiệm & Định kỳ (`06.11` – `06.12`, `06.16`):**
  - Quản lý các **Hũ mục tiêu tiết kiệm** (tên mục tiêu, số tiền cần đạt, hạn hoàn thành, tiến độ hiện tại, gợi ý mức góp hàng tháng, nạp tiền vào hũ).
  - Thiết lập **Giao dịch định kỳ** (lặp hằng tuần/tháng kèm nhắc trước khi đến hạn).
- **Tài chính nhóm (`06.13` – `06.15`, `06.17`):**
  - **Quỹ chung nhóm sinh viên:** Số dư quỹ, lịch sử đóng góp của từng thành viên, khoản chi nhóm cần xác nhận.
  - **Chia hóa đơn nhóm:** Chia theo 3 chế độ (*Chia đều / Theo tiền / Theo %*) và gửi yêu cầu thanh toán tới từng thành viên.
  - **Thanh toán & Đối soát công nợ:** Lọc *Tất cả / Cần trả / Cần thu*, gửi nhắc nhở, đánh dấu đã thanh toán.

---

### Phân hệ 07 — Trung tâm giải trí & Minigame

- **Hub giải trí, BXH & Hướng dẫn (`07.01` – `07.03`):**
  - Trang chủ giải trí, bảng xếp hạng so tài cùng bạn bè theo từng trò chơi, màn hình hướng dẫn luật chơi chi tiết.
- **Game 1 — Cờ Caro / XO (`07.04` – `07.06`):**
  - Bàn 3×3; chọn chế độ **Với máy** (3 độ khó: *Dễ / Vừa / Khó*) hoặc **2 người cùng máy**; chọn quân *X* hoặc *O*; theo dõi tỉ số và màn hình kết quả ván.
- **Game 2 — Xếp hình trượt / Sliding Puzzle (`07.07` – `07.10`):**
  - Chọn kích thước bàn **3×3 (Dễ) / 4×4 (Vừa) / 5×5 (Khó)**; đếm thời gian và số lượt di chuyển; tạm dừng (dừng đồng hồ); lưu kỷ lục thời gian hoàn thành.

---

### Phân hệ 08 — Cá nhân & Cài đặt hệ thống

- **Hồ sơ cá nhân (`08.01` – `08.05`, `08.16` – `08.17`):**
  - Trang cá nhân (thống kê Bài viết / Bạn bè / Nhóm; 3 tab *Hoạt động / Đã lưu / Ảnh*).
  - Chỉnh sửa hồ sơ cá nhân & cập nhật/xóa ảnh đại diện (chụp camera hoặc chọn từ thư viện).
  - Kho nội dung đã lưu (lọc *Tất cả / Bài viết / Tài liệu / Liên kết*) và quản lý Thông tin sinh viên (Trường, Ngành, Lớp, Khóa học, MSV).
- **Quyền riêng tư & Bảo mật (`08.06` – `08.09`):**
  - Quyền riêng tư: phạm vi hiển thị hồ sơ (*Mọi người / Bạn bè / Chỉ mình tôi*), ẩn/hiện trường-ngành, email, trạng thái trực tuyến, lọc tin nhắn từ người lạ.
  - Quản lý tài khoản, đổi mật khẩu (kiểm tra độ mạnh 4 tiêu chí), danh sách người dùng đã chặn & bỏ chặn.
- **Cài đặt hệ thống & Menu (`08.10` – `08.15`):**
  - Cài đặt thông báo đẩy theo từng loại (tin nhắn, kết bạn, bình luận, lịch học/deadline, âm thanh).
  - Lịch nhắc nhở học tập định kỳ (nhắc trước giờ học 5/15/30 phút; nhắc trước deadline 1/2/3 ngày; tự động nhắc lại hằng ngày).
  - Tùy chỉnh giao diện: chế độ **Sáng / Tối / Hệ thống**, cỡ chữ (**Nhỏ / Vừa / Lớn**), giảm hiệu ứng chuyển động (kèm khung xem trước).
  - Ngôn ngữ: **Tiếng Việt / English / Theo thiết bị** (kèm khung xem trước).
  - Menu điều hướng cá nhân (`08.15`): trung tâm lối tắt dẫn nhanh tới toàn bộ tính năng.

---

### Phân hệ 09 — Trạng thái Kiểm thử, Lỗi & Xác nhận

- **Kiểm tra dữ liệu đầu vào (Validation):** Hiển thị thông báo rõ ràng khi đăng nhập sai, đăng bài viết trống nội dung, tạo sự kiện thiếu tiêu đề, nhập giao dịch số tiền `<= 0`.
- **Trạng thái trống (Empty state):** Giao diện hướng dẫn thao tác khi chưa có cuộc trò chuyện/dữ liệu.
- **Hộp thoại xác nhận & Phản hồi:** Xác nhận đăng xuất, xác nhận xóa dữ liệu (sự kiện, giao dịch), thông báo lưu/nộp bài thành công.

---

## 4. Định hướng triển khai cho kế hoạch 4 ngày / 3 thành viên

- **Nguyên tắc cốt lõi:** Toàn bộ 9 phân hệ đều phải chạy thật (không làm màn hình tĩnh giả lập), nhưng tối ưu kiến trúc để chạy kịp deadline **14/12/2026**:
  - Sau khi hoàn tất **B2 (đọc slide môn Cross-Platform)**, nhóm sẽ chốt ngay **Tech Stack, Database Schema và kiến trúc chia module**.
  - Dựng sẵn một bộ khung chuẩn dùng chung (**Design System "Paper & Coffee" + Navigation 5 tab + Schema DB + Auth cơ bản của Phân hệ 01**) để **3 thành viên phát triển song song 3 cụm tính năng** mà không giẫm chân nhau:
    - **Luồng A (Social & Community):** Phân hệ 02 (Bảng tin, Tìm kiếm, Thông báo) + Phân hệ 03 (Chat, Gọi video nhóm, Nhóm, Bạn bè) + Phân hệ 04 (Cộng đồng, Sự kiện, Bản đồ, Đặt phòng, Đồ thất lạc).
    - **Luồng B (Academic & Tools):** Phân hệ 05 (Lịch học, TKB, Lịch thi, Deadline, Môn học, GPA, Pomodoro, Flashcard, Quiz, PDF/Ghi chú, Mindmap, OCR).
    - **Luồng C (Finance, Game, Settings & QA):** Phân hệ 06 (Thu chi, Ngân sách, Báo cáo, Tiết kiệm, Định kỳ, Quỹ nhóm/Công nợ) + Phân hệ 07 (XO, Sliding Puzzle, BXH) + Phân hệ 08 & 09 (Hồ sơ, Cài đặt, Dark Mode, Đa ngôn ngữ, Validation/Error states).
  - Ưu tiên tái sử dụng các thư viện ổn định (PDF viewer, QR generator, Camera/OCR, Image picker, Chart, WebRTC/Video call SDK, Local/Cloud DB) thay vì tự viết lại từ đầu những phần hạ tầng nặng.
