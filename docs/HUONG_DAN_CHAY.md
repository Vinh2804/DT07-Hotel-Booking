# Hướng dẫn chạy trên máy (Windows)

## 1. Chuẩn bị

- JDK 21 trở lên (khuyên dùng JDK 21 LTS), PostgreSQL (16 trở lên), pgAdmin, Git.
- Không cần cài Maven: `backend/mvnw.cmd` (Maven Wrapper) tự tải Maven ở lần chạy đầu.

## 2. Tạo CSDL

Trong pgAdmin: chuột phải **Databases**, chọn **Create → Database…**, đặt tên `hotelcore`. Không cần tạo bảng; ứng dụng tự chạy `database/migrations` bằng Flyway.

## 3. Chạy ứng dụng

Cách 1 (đơn giản nhất): mở cmd tại thư mục gốc của repo:
```
scripts\chay-local.cmd mật_khẩu_postgres
```

Cách 2: gõ lệnh trực tiếp (Maven Wrapper đã có sẵn trong `backend/`, không cần cài Maven và không cần chép gì). Ở lần chạy đầu `mvnw.cmd` tự tải Maven (khoảng 10 MB):
```
cd backend
set DB_PASSWORD=mật_khẩu_postgres
mvnw.cmd spring-boot:run
```

Cách 3: NetBeans. File → Open Project → chọn thư mục `backend`. Chuột phải dự án → **Run Maven → Goals…** → gõ `spring-boot:run`, và đặt biến môi trường `DB_PASSWORD` trước khi mở NetBeans (hoặc sửa `spring.datasource.password` trong một tệp `application-local.properties` không commit).

Khi thấy dòng `Started HotelCoreApplication` là xong. Mở **http://localhost:8080** và đăng nhập bằng tài khoản demo trong README.

## 2a. Chạy với dữ liệu do nhóm sinh

Dùng một CSDL **trống** (ví dụ tạo thêm `hotelcore_team`, rồi đặt `DB_URL=jdbc:postgresql://localhost:5432/hotelcore_team`) và thêm `team` vào lệnh: `scripts\chay-local.cmd mật_khẩu team`. Lần chạy đầu mất thêm vài chục giây để nạp 10.000 phiếu đặt và 100.000 dòng lịch sử. Đăng nhập: `khach1@gmail.com`, `nv2@hoteldt07.vn`, mật khẩu `Demo@123`. Muốn đổi qua lại giữa hai bộ dữ liệu trên cùng một CSDL thì chạy `scripts/reset-database.sql` trước.

## 2b. Dùng CSDL khác tên hoặc máy khác

Đặt biến môi trường `DB_URL` (ví dụ `jdbc:postgresql://localhost:5432/Hotel_Booking`), `DB_USER`, `DB_PASSWORD`.

## 4. Xử lý lỗi thường gặp

| Lỗi | Cách xử lý |
|---|---|
| `password authentication failed` | Sai mật khẩu PostgreSQL hoặc chưa `set DB_PASSWORD` trong cửa sổ cmd đang chạy |
| `database "hotelcore" does not exist` | Chưa tạo CSDL ở bước 2 |
| `Migration checksum mismatch` | Đã sửa tệp V1 hoặc V2 sau khi chạy. Chạy `scripts/reset-database.sql` trong pgAdmin rồi chạy lại ứng dụng |
| `Unsupported Database: PostgreSQL 19` hoặc cảnh báo Flyway về phiên bản | Cảnh báo là bình thường; nếu bị chặn hẳn, dùng PostgreSQL 16 (hoặc Docker) |
| `Java 26 is not supported by the current version of Byte Buddy` | Cấu hình đã bật cờ `-Dnet.bytebuddy.experimental=true` khi chạy bằng `spring-boot:run`; nếu vẫn lỗi hãy dùng JDK 21 |
| Trang báo "Không tải được danh mục" hoặc 401 | Ứng dụng khởi động lại thì phiên đăng nhập mất; đăng nhập lại |
| Port 8080 đã dùng | Tắt ứng dụng cũ (dự án `hotel-pms`) hoặc đặt `server.port=8081` |
| Đặt phòng báo `CHECKIN_IN_PAST` | Ngày nhận ở quá khứ; chọn từ hôm nay trở đi |
