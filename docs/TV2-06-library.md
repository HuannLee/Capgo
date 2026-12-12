# TV2-06 · Tài liệu học tập

## Luồng trên thiết bị

Từ Tiện ích → Tài liệu học tập, nhấn Thêm để nhập file, tạo ghi chú, tạo sơ đồ, quét chữ hoặc chủ động đồng bộ. Nhấn một dòng để mở, dấu ba chấm để quản lý. Thư mục là nhãn, không được dùng làm đường dẫn. Tên trùng được đề xuất thêm số. File nhập có UUID riêng trong Documents của ứng dụng. Giới hạn 50 × 1024² byte, kiểm tra kích thước thực và đuôi PDF, DOCX, PPTX, JPG, PNG. DOCX và PPTX cần ứng dụng đọc tương ứng.

- PDF dùng pdfx để render từng trang. Kéo thanh tiến độ hoặc bấm số trang. Dấu trang mở danh sách dấu và chú thích. Mục Đọc tiếp ưu tiên PDF có thời gian đọc gần nhất. Chú thích là vùng tô, đường gạch hoặc ghim trên ảnh trang, không chọn ký tự. Dùng Di chuyển để zoom và pan. Lưu để ghi lớp phủ, Hủy để bỏ bản nháp. PDF gốc không đổi.
- Ghi chú lưu văn bản và các khoảng định dạng, nhãn, liên kết HTTPS và tham chiếu file hoặc trang. Định dạng vùng đã chọn hoặc bật kiểu trước khi gõ. Sơ đồ dùng chủ đề trung tâm và các nhánh cha con. Chọn nhánh rồi thêm, kéo để di chuyển, nhấn bút để sửa, chọn Nối chủ đề rồi chọn cha mới. Không cho tạo chu trình.
- Tự lưu sau 850 ms ngừng nhập, khi ứng dụng ra nền và khi quay lại. Nội dung thay đổi tạo snapshot trong cùng transaction. Khôi phục tạo phiên bản kế tiếp. Không hỗ trợ đồng chỉnh sửa.
- Camera sau và ảnh thư viện dùng ML Kit Latin trên thiết bị. Tự động kiểm tra frame tối đa mỗi 400 ms, chụp ảnh khi phát hiện chữ và nhận dạng lại ảnh tĩnh. Thời gian trong màn kiểm tra là lần nhận dạng ảnh tĩnh. PDF có font Roboto đóng gói kèm giấy phép. Chia sẻ PDF qua hộp thoại Android tạo bản sao riêng, không thể thu hồi bản sao đó.

## SQLite v17

Bản Calendar Test trước đây dùng v14, nhánh Pomodoro dùng v16. Khi mở bản cũ, kiểm tra PRAGMA table_info và chỉ thêm cột thiếu vào documents_local, giữ course_id, file_url, resource_kind, local_path và các bảng khác. Lịch sử và hàng chờ thu hồi dùng khóa gồm user_id và document_id. Dữ liệu đã nhận có ID cục bộ riêng cho từng tài khoản. Không hạ phiên bản. Phối hợp với các nhánh khác để giữ migration của cả hai khi tích hợp. Không cài lại bản v14 trực tiếp trên DB đã nâng lên v17.

Chạy flutter test --no-pub test/features/documents. Có thể đặt CAPGO_V14_FIXTURE trỏ tới bản sao SQLite v14 đã đóng và nhất quán. Test dùng thư mục tạm, không sửa bản nguồn. Bài v16 mô phỏng các bảng tính năng khác, không thay thế việc thử trên bản cài Pomodoro thật.

## Nhóm trưởng · triển khai Supabase

1. Rà soát và chạy supabase/migrations/20261212_tv206_documents.sql sau schema.sql trên staging. Giữ policy Owner full access của documents. Kiểm tra không có policy đọc rộng hơn trên documents hoặc storage.objects. Bucket documents phải riêng tư và hỗ trợ file tối đa 50 MiB.
2. Cấp quyền từ nguồn đã xác minh trên máy chủ vào document_audience(owner_id, viewer_id, scope). Với friends, chỉ cấp cho hai chiều của quan hệ đã chấp nhận. Với class, dùng danh sách thành viên lớp chính thức. Xóa grant khi hủy kết bạn, chặn hoặc rời lớp. Không giao quyền ghi bảng này cho client. Không dùng trường class_name tự sửa hoặc policy friendships hiện tại làm căn cứ duy nhất. Chưa có tác vụ server duy trì các grant này trong repo.
3. Cấu hình SUPABASE_URL và SUPABASE_ANON_KEY bằng dart-define của dự án. Không dùng service_role trong app. Demo offline không xuất bản. Kiểm thử bằng chủ sở hữu, người được cấp và tài khoản thứ ba. Kiểm tra cả đọc metadata lẫn tải đối tượng trực tiếp và thử lại sau thu hồi.
4. Thử đặt quyền Bạn bè hoặc Lớp học, chuyển sang Riêng tư, xóa, mất kết nối rồi vào lại thư viện. Ứng dụng đồng bộ lúc vào thư viện, khi mạng trở lại trong màn và sau thao tác. Thêm → Đồng bộ tài liệu để thử lại. Chia sẻ chỉ lọc tài liệu đã được máy chủ xác nhận hoặc được nhận. Quyền mới chưa có grant ở trạng thái chờ. Khi chưa kết nối, quyền cũ có thể còn hiệu lực đến lần đồng bộ thành công.

Đây là luồng xuất bản chỉ đọc. Nội dung riêng tư, lịch sử, dấu trang và chú thích riêng của người đọc không đồng bộ lên máy chủ. File nhận đã lưu trên máy có thể được đọc offline đến khi thiết bị kết nối lại và làm mới danh sách. Đồng bộ không phải dịch vụ sao lưu hoặc khôi phục dữ liệu của chủ sở hữu trên máy mới.
