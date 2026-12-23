# Hotel_Booking – CSDL Quản lý đặt phòng khách sạn (PostgreSQL)

Đồ án cơ sở dữ liệu: hệ thống quản lý đặt phòng khách sạn nhiều cơ sở, xây dựng trên **PostgreSQL**
(27 bảng: 23 bảng gốc + 4 bảng bổ sung `room_maintenance`, `overbooking_policies`, `confirmation_policies`, `invoices`).

## Chức năng chính
- Quản lý khách sạn, loại phòng, phòng, bảng giá theo thời gian; giá đặt phòng được **chốt** tại thời điểm đặt.
- Đặt phòng cá nhân / theo đoàn, chống trùng lịch phòng bằng `EXCLUDE USING gist`.
- Vòng đời đặt phòng: `PENDING → CONFIRMED → CHECKED_IN → COMPLETED` (+ `CANCELLED`, `NO_SHOW`), lưu lịch sử trạng thái.
- Gia hạn, đổi phòng (kể cả giữa kỳ), nhận/trả phòng, dịch vụ phát sinh, hóa đơn.
- Thanh toán, đặt cọc nhiều lần, hoàn tiền (không vượt số đã thu, không xóa vật lý).
- Sự cố, bàn giao ca, nhật ký hoạt động chỉ đọc, sao lưu/khôi phục.
- Phân quyền theo vai trò (RBAC) và Row Level Security.

## Cấu trúc thư mục
| File | Nội dung |
|---|---|
| `00_create_database.sql` | Tạo CSDL `"Hotel_Booking"` (chạy 1 lần) |
| `01_extensions_and_drop.sql` | Cài extension, xóa đối tượng cũ |
| `02_create_tables.sql` | Tạo toàn bộ bảng |
| `03_create_indexes.sql` | Tạo index |
| `04_functions_utils.sql` | Hàm tiện ích |
| `05_triggers.sql` | Toàn bộ trigger |
| `06_procedures_business.sql` | Thủ tục nghiệp vụ |
| `07_views_reports.sql` | View và báo cáo |
| `08_queries_business.sql` | 20+ truy vấn nghiệp vụ |
| `09_permissions_security.sql` | `CREATE ROLE`, `GRANT`, `REVOKE` |
| `10_audit_testing.sql` | Kiểm thử và nhật ký |
| `11_backup_restore_guide.sql` | Hướng dẫn sao lưu / khôi phục |
| `12_insert_seed_data.sql` | Dữ liệu mẫu |
| `run_all.sql` | Chạy cả dự án theo đúng thứ tự |

## Yêu cầu
- PostgreSQL 14 trở lên (khuyến nghị 16), có extension `btree_gist` và `pgcrypto` (gói contrib).
- Tài khoản có quyền `CREATEDB` và `CREATE EXTENSION` (ví dụ `postgres`).

## Cách chạy
Chạy toàn bộ (từ thư mục dự án):
```bash
psql -U postgres -d postgres -f run_all.sql
```
Hoặc chạy từng file theo thứ tự: `00 → 01 → … → 07 → 12 → 08 → 09 → 10`.
**Dữ liệu mẫu (file 12) phải chạy trước các file 08, 09, 10.**

> Tên CSDL viết hoa nên khi kết nối phải có nháy kép: `psql -U postgres -d "Hotel_Booking"`.

## Lưu ý bảo mật
- Mật khẩu trong file phân quyền / dữ liệu mẫu chỉ là mẫu, **đổi trước khi dùng thật**.
- Không đưa file sao lưu (`*.dump`, `*.backup`) lên git (đã có trong `.gitignore`).
