# Ghi chú thiết kế và việc cần nhóm xác nhận

## Các quyết định trong bản demo

1. **Đặt theo phòng cụ thể.** Giao diện cho khách chọn từng phòng (như mẫu HotelCore), nên phiếu đặt ghi luôn `room_id` vào `reservation_rooms`. Nhờ vậy Exclusion Constraint `excl_reservation_rooms_overlap` chống đặt trùng ngay ở CSDL. Lược đồ vẫn hỗ trợ đặt theo loại phòng (room_id rỗng, gán phòng khi nhận phòng); các dòng đặt theo loại phòng chưa được tính vào "phòng trống" của API tìm phòng. Nếu nhóm muốn đặt theo loại phòng, cần bổ sung bước đếm tồn theo loại phòng trong giao dịch có khóa.
2. **Ghi bằng JPA, đọc bằng SQL.** Thao tác ghi (đặt, huỷ, xác nhận, nhận và trả phòng, thu tiền, đổi trạng thái phòng) dùng Entity và Repository (đáp ứng yêu cầu ORM). Các truy vấn đọc tổng hợp nhiều bảng dùng JdbcTemplate với SQL rõ ràng trong lớp `Sql`.
3. **Entity không dùng Lombok.** 23 Entity trong `backend/.../model` lấy từ bộ do AI khác tạo, được chuyển sang getter/setter viết tay để khỏi phải cấu hình Lombok trong NetBeans. Nội dung ánh xạ giữ nguyên. Chạy với `ddl-auto=none` (lược đồ do Flyway tạo), nên Hibernate không kiểm tra Entity với bảng khi khởi động.
4. **Trạng thái phòng hiển thị** suy ra từ dữ liệu: MAINTENANCE/INACTIVE theo `room_status`; OCCUPIED nếu có lượt phân phòng chưa đóng; BOOKED nếu có dòng đặt ACTIVE còn hiệu lực; còn lại FREE. Trạng thái "Đang dọn" của giao diện mẫu không có trong CSDL (`room_status` chỉ có ACTIVE, MAINTENANCE, INACTIVE) nên đã bỏ.
5. **Giá.** Giá mỗi đêm lấy từ `rate_plans` còn hiệu lực, không có thì dùng `base_price`; vì `reservation_rooms` chỉ có một `nightly_price` nên lưu giá trung bình mỗi đêm.
6. **Thu tiền, nhận và trả phòng.** Nhận phòng chỉ khi phiếu đã xác nhận (có thể bật chặn nhận sớm bằng `app.booking.allow-early-checkin=false`); trả phòng chỉ khi đã thu đủ (nếu không trả 409 `UNPAID_BALANCE`); huỷ phiếu đã thu tiền tự tạo `refunds` trạng thái PENDING (trigger CSDL kiểm tra không hoàn quá số đã thu).
7. **Nhật ký.** Mỗi thao tác ghi `reservation_status_history` và `activity_logs` (chỉ thêm, trigger chặn sửa và xoá).

## Giới hạn của bản demo

- Phiên đăng nhập lưu trong bộ nhớ (mất khi khởi động lại); chưa dùng JWT hay Spring Security. Mật khẩu tài khoản mẫu là mật khẩu demo.
- Ứng dụng dùng một tài khoản CSDL; **chưa áp dụng** vai trò CSDL và Row-Level Security như mô tả trong sheet `Java_Tich_hop` của `CSDL_Java.xlsx`.
- Chưa gọi các function và procedure của Vương (`fn_available_rooms`, `fn_create_reservation`, `sp_confirm_reservation`, `sp_check_in`...) vì chưa có tệp SQL của chúng. Khi có thể thay `Sql.ROOMS_AVAILABLE` và các thao tác trong `BookingService` bằng lời gọi `SELECT fn_...` / `CALL sp_...` (JdbcTemplate), nhớ `sp_set_context` trong cùng giao dịch.
- Chưa có: đổi ngày, đổi phòng, đặt đoàn nhiều phòng, dịch vụ phát sinh, sự cố, bàn giao ca, sao lưu (các bảng đã có trong lược đồ), Redis cache.

## Cần nhóm xác nhận

- Trạng thái hoàn tiền `refund_status` (PENDING, COMPLETED, REJECTED) là giả định của người viết V1 vì tài liệu chưa liệt kê đủ.
- Có dùng `V1__init_schema.sql` này làm migration chính thức hay dùng `02_create_tables.sql` của Vương (cần đối chiếu để hai bản không lệch nhau).
- Cách đặt phòng cuối cùng: theo phòng cụ thể (như demo) hay theo loại phòng.

## Bộ dữ liệu của nhóm

- Dữ liệu gốc có nhiều điểm không khớp quy tắc; đã làm sạch để nạp được và ghi lại ở `database/seed/QUALITY_REPORT.md`. Danh sách đề nghị sửa bộ sinh dữ liệu nằm ở mục 5 của báo cáo đó.
- Với 10.000 phiếu và 2.000 khách, các danh sách quản trị chỉ trả 100 dòng mới nhất và có ô tìm kiếm (mã phiếu, tên khách, CCCD, email).
- Dữ liệu nhóm chưa có thanh toán nên doanh thu bằng 0 và phải "Thu tiền" trước khi trả phòng.
