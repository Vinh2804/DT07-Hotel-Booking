# HotelCore – Quản lý khách sạn và đặt phòng (DT07)

Đồ án Cơ sở dữ liệu – Nhóm 5. Hệ thống gồm hai giao diện web (khách hàng và quản trị/lễ tân), backend Spring Boot và cơ sở dữ liệu PostgreSQL.

```
Trình duyệt (frontend/index.html)  ──HTTP/JSON──►  Spring Boot (backend/)  ──JPA + JDBC──►  PostgreSQL (database/migrations)
```

## Chức năng

**Khách hàng:** đăng nhập, tìm phòng trống theo chi nhánh, hạng phòng, ngày và số khách; giữ chỗ phòng; xem và huỷ đặt phòng của mình.
**Quản trị, quản lý, lễ tân:** tổng quan (số phòng, phòng trống, đơn chờ, doanh thu, theo chi nhánh), danh sách phòng và đổi trạng thái (bảo trì/mở lại), danh sách khách hàng, quản lý đặt phòng (xác nhận, thu tiền, nhận phòng, trả phòng, huỷ).
**Chống đặt trùng phòng** nằm ở tầng cơ sở dữ liệu (Exclusion Constraint của PostgreSQL), ứng dụng chỉ chuyển lỗi thành HTTP 409.

## Công nghệ

Java 21, Spring Boot 3.5, Spring Data JPA/Hibernate, Flyway, PostgreSQL 16 trở lên, HTML/CSS/JavaScript thuần (không cần build). Redis dùng cho cache tìm phòng (phần của Phạm Quang Vinh) chưa gắn vào bản này.

## Cấu trúc thư mục

| Thư mục | Nội dung |
|---|---|
| `backend/` | Mã Spring Boot (`com.hotelcore`): `model` (23 Entity), `repository`, `service`, `web` (API), `config`, `security`, `exception`, `dto` |
| `frontend/` | `index.html`: giao diện hai vai trò, gọi API bằng `fetch` |
| `database/` | `migrations/V1` (lược đồ); `seed/demo` (dữ liệu nhỏ), `seed/team` (dữ liệu của nhóm), `seed/raw` (CSV gốc), `seed/QUALITY_REPORT.md` |
| `documents/` | Tài liệu của nhóm (ví dụ `CSDL_Java.xlsx`) |
| `docs/` | Hướng dẫn chạy, hướng dẫn Git, mô tả API, ghi chú thiết kế |
| `scripts/` | Tiện ích: chạy trên máy, đặt lại CSDL |
| `test/` | Bộ yêu cầu API mẫu (`api-smoke.http`) |

## Chạy nhanh bằng Docker

```
copy .env.example .env        (sửa DB_PASSWORD)
docker compose up --build
```
Mở http://localhost:8080. Lần chạy đầu Flyway tự tạo 23 bảng và nạp dữ liệu mẫu. Muốn dùng **dữ liệu do nhóm sinh** (10.000 phiếu đặt): đặt `SEED_PROFILE=team` trong `.env`.

## Chạy trên máy (không Docker)

1. Cài JDK 21 trở lên, PostgreSQL, Git.
2. Trong pgAdmin tạo CSDL tên `hotelcore`.
3. Mở cmd tại thư mục repo: `scripts\chay-local.cmd mật_khẩu_postgres` (dữ liệu của nhóm: thêm `team` ở cuối, ví dụ `scripts\chay-local.cmd mật_khẩu team`)
4. Mở http://localhost:8080.

Xem chi tiết và cách xử lý lỗi ở [docs/HUONG_DAN_CHAY.md](docs/HUONG_DAN_CHAY.md).

## Tài khoản (mật khẩu mọi tài khoản: `Demo@123`)

| Vai trò | Dữ liệu demo nhỏ | Dữ liệu của nhóm (`SEED_PROFILE=team`) |
|---|---|---|
| Khách hàng | `lan.nguyen@demo.vn` (còn `hung.tran@`, `khang.le@`, `ha.pham@demo.vn`) | `khach1@gmail.com` đến `khach2000@gmail.com` |
| Quản lý | `quanly@hotelcore.vn` | `nv2@hoteldt07.vn` (và các nhân viên MANAGER khác) |
| Lễ tân | `letan.hn@hotelcore.vn` | `nv5@hoteldt07.vn` (và các nhân viên RECEPTIONIST khác) |
| Quản trị hệ thống | `admin@hotelcore.vn` | `nv1@hoteldt07.vn` |

## Đẩy lên Git, API, thiết kế

- [docs/HUONG_DAN_GIT.md](docs/HUONG_DAN_GIT.md): cách đẩy repo này lên Git chung của nhóm.
- [docs/API.md](docs/API.md): danh sách API và ví dụ.
- [docs/GHI_CHU_THIET_KE.md](docs/GHI_CHU_THIET_KE.md): các quyết định thiết kế, giới hạn, việc cần nhóm xác nhận.

## Đã kiểm chứng đến đâu

- Bộ dữ liệu của nhóm (10.000 phiếu đặt) nạp sạch vào PostgreSQL 16 sau khi làm sạch; **dữ liệu gốc có nhiều chỗ không khớp quy tắc** (xem `database/seed/QUALITY_REPORT.md`).
- Hai migration V1 và V2 chạy sạch trên PostgreSQL 16 (kiểm tra thật).
- Mọi câu SQL đọc và các thao tác ghi quan trọng (đặt trùng phòng bị chặn, hoàn tiền vượt số bị chặn, phân phòng trùng bị chặn) đã chạy thử trên PostgreSQL thật.
- Giao diện đã chạy thử trên trình duyệt thật cùng một backend giả lập dùng đúng các câu SQL này: đăng nhập hai vai trò, tìm và đặt phòng, đặt trùng, huỷ, xác nhận, thu tiền, nhận và trả phòng, đổi trạng thái phòng (20 kiểm tra đạt).
- Mã Java đã biên dịch thử về cú pháp và kiểu dữ liệu nhưng **chưa chạy thật với Maven và Spring Boot** (môi trường soạn không tải được thư viện Maven). Lần chạy đầu trên máy của bạn có thể cần chỉnh nhỏ; gửi log lỗi để được sửa.
