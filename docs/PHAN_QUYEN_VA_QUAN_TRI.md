# Phân quyền 4 vai trò, báo cáo và cổng Quản trị

## Ai làm được gì

| Vai trò | Giao diện | Chức năng |
|---|---|---|
| Quản trị (ADMIN) | `admin.html` (tự chuyển tới sau khi đăng nhập) | Quản lý tài khoản (khóa, mở khóa, đặt lại mật khẩu), phân quyền người dùng, nhật ký hoạt động, sao lưu, khôi phục dữ liệu |
| Quản lý (MANAGER) | `index.html`, giao diện nhân viên | Báo cáo doanh thu, báo cáo công suất phòng; thêm và sửa khách sạn, loại phòng, phòng, bảng giá; xử lý đặt phòng |
| Lễ tân (RECEPTIONIST) | `index.html`, giao diện nhân viên | Xác nhận, nhận phòng, trả phòng, thu tiền, thêm hoặc xóa dịch vụ phát sinh, xem hóa đơn; chỉ xem phòng, loại phòng, khách sạn, bảng giá |
| Khách hàng (CUSTOMER) | `index.html`, giao diện khách | Tìm phòng trống, đặt, đổi ngày, hủy, thanh toán, xem lịch sử |

Quy tắc kiểm tra nằm ở một chỗ: `security/Permissions.java`, gọi từ `AuthInterceptor`. Giao diện chỉ ẩn nút cho gọn, máy chủ mới là nơi chặn (HTTP 403).

## Đăng nhập một cửa

Chỉ có một màn đăng nhập (trang chính `index.html`), không phải chọn "Khách hàng" hay "Nhân viên". Máy chủ trả về vai trò thật của tài khoản và giao diện tự chuyển theo vai trò đó:

| Gõ vào ô Tên đăng nhập | Vai trò | Vào giao diện |
|---|---|---|
| `khach1@gmail.com` (email của khách) | Khách hàng | Đặt phòng của khách |
| `nv2@nhanvien` hoặc `nv2@hoteldt07.vn` | Quản lý | Giao diện nhân viên, có báo cáo, sửa danh mục |
| `nv5@nhanvien` hoặc `nv5@hoteldt07.vn` | Lễ tân | Giao diện nhân viên, danh mục chỉ xem |
| `nv1@quantri` hoặc `nv1@hoteldt07.vn` | Quản trị | Chuyển sang `admin.html` (5 chức năng hệ thống) |

- Đuôi `@nhanvien` chỉ nhận tài khoản Quản lý hoặc Lễ tân, đuôi `@quantri` chỉ nhận tài khoản Quản trị. Gõ sai nhóm (ví dụ `nv1@nhanvien`) thì báo "Sai tên đăng nhập hoặc mật khẩu" như khi sai mật khẩu.
- Đuôi chỉ là cách gõ cho gọn. Vai trò và quyền luôn lấy từ cơ sở dữ liệu và được máy chủ kiểm tra ở từng lệnh gọi, nên gõ đuôi nào cũng không tự nâng quyền được. Dữ liệu tài khoản của nhóm không bị đổi.
- Dữ liệu demo nhỏ: `quanly@nhanvien` (Quản lý), `letan.hn@nhanvien` (Lễ tân), `admin@quantri` (Quản trị). Mật khẩu mẫu của mọi tài khoản: `Demo@123`.
- `admin.html` không có màn đăng nhập riêng: mở thẳng khi chưa đăng nhập sẽ được chuyển về trang đăng nhập.

## Chạy

1. Chạy `mvnw.cmd spring-boot:run` như bình thường. Flyway tự áp `V4__seed_services.sql` (5 dịch vụ mẫu cho mỗi khách sạn).
2. Mở `http://localhost:8080`, đăng nhập bằng một trong các tài khoản ở bảng trên.

## Sao lưu và khôi phục (pg_dump)

- Cần `pg_dump`, `pg_restore` trong PATH, hoặc đặt biến môi trường `PG_BIN` trỏ tới thư mục `bin` của PostgreSQL (ví dụ `C:\Program Files\PostgreSQL\19\bin`) trước khi chạy ứng dụng.
- Mật khẩu CSDL lấy từ `DB_PASSWORD` (đặt bằng `set DB_PASSWORD=...` trong cmd), truyền cho `pg_dump` bằng biến môi trường, không ghi vào tệp nào.
- Tệp sao lưu nằm ở thư mục `backups/` cạnh nơi chạy ứng dụng (đổi bằng `BACKUP_DIR`). Thư mục này đã được ignore, không đưa lên Git.
- Khôi phục là thao tác xóa dữ liệu hiện tại: phải gõ `KHOI PHUC`, hệ thống kiểm tra checksum, tự sao lưu bản trước khi khôi phục, và tự quay về nếu nạp lỗi. Tài khoản đang dùng phải có quyền sở hữu CSDL (extension `btree_gist`).

## Dữ liệu và báo cáo

- Doanh thu ghi nhận: các phiếu đã trả phòng, tính theo ngày trả phòng thực tế, gồm tiền phòng (trừ dòng đã hủy) và dịch vụ phát sinh. Doanh thu đã thu: các khoản thanh toán thành công theo ngày thanh toán.
- Công suất phòng: số đêm-phòng có khách chia cho (số phòng không ngừng hoạt động nhân số ngày).
- Tiền dịch vụ được cộng vào số tiền phải trả của phiếu, nên trả phòng và thu tiền tự tính đúng.
