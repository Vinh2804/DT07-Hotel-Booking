# Báo cáo chất lượng bộ dữ liệu do nhóm sinh

Nguồn: 8 tệp CSV trong `raw/` (`hotels`, `employees`, `customers`, `room_types`, `rooms`, `reservations`, `reservation_rooms`, `reservation_status_history`).
Chuyển sang SQL bằng `scripts/build_team_seed.py` (chạy lại được, kết quả giống nhau). Kết quả: `team/V2__team_data.sql`.

## 1. Quy mô sau khi nạp

| Bảng | Số dòng |
|---|---|
| hotels / room_types / rooms | 5 / 20 / 100 |
| customers | 2000 |
| employees | 30 |
| accounts (tạo thêm: 30 nhân viên + 2.000 khách) | 2.030 |
| reservations / reservation_rooms | 10,000 / 10,000 |
| reservation_status_history | 100,000 |

Nạp vào PostgreSQL 16 khoảng 3 giây; không vi phạm ràng buộc nào của `V1__init_schema.sql`.

## 2. Dùng CSV, không dùng XLSX

Các tệp `.xlsx` bị Excel đổi số điện thoại và CCCD thành số nên **mất số 0 đầu** (ví dụ `0928728463` thành `928728463`). Tệp CSV đúng. Bản `customers_3_.xlsx` có cùng nội dung với `customers.xlsx`. Chỉ dùng CSV.

## 3. Những chỗ dữ liệu gốc không khớp quy tắc (cần Trường sửa bộ sinh)

| # | Vấn đề trong dữ liệu gốc | Số lượng | Hệ quả |
|---|---|---|---|
| 1 | Loại phòng của dòng đặt (`room_type_id`) khác loại của phòng được gán (`room_id`) | 9,503 / 10,000 dòng | Phòng và loại phòng mâu thuẫn nhau |
| 2 | Dòng đặt còn `ACTIVE` dù phiếu đã `CANCELLED` hoặc `NO_SHOW` | 3,308 dòng | Phiếu đã huỷ vẫn chiếm phòng |
| 3 | Hai dòng `ACTIVE` chồng lịch trên cùng một phòng (vi phạm BR21, Exclusion Constraint từ chối) | 3,042 cặp | **Không nạp được nguyên trạng** |
| 4 | Phiếu đặt đoàn (`GROUP`) chỉ có 1 phòng, trong khi đặt đoàn phải từ 2 phòng | 5.050 phiếu | Sai quy tắc nghiệp vụ |
| 5 | Lịch sử trạng thái ngẫu nhiên: mọi dòng có lý do "Cap nhat tu dong", có cả bước PENDING sang COMPLETED rồi COMPLETED về PENDING; trạng thái cuối trong lịch sử chỉ khớp trạng thái phiếu ở khoảng 17% phiếu | 100.000 dòng | Lịch sử không có ý nghĩa nghiệp vụ |
| 6 | Phiếu đặt trước ngày khách sạn được tạo (2026-01-01) | 5,425 phiếu | Mốc thời gian phi lý |
| 7 | Phiếu `PENDING`/`CONFIRMED` đã quá ngày nhận phòng | 3,358 phiếu | Trạng thái lỗi thời |
| 8 | Phiếu `CHECKED_IN` đã quá ngày trả phòng (khách đáng lẽ đã trả) | 1,637 phiếu | Trạng thái lỗi thời |
| 9 | Mọi phiếu đều ở quá khứ (ngày trả muộn nhất 2026-12-07), không có đặt phòng tương lai | 10.000 | Demo tìm phòng thấy mọi phòng đều trống |
| 10 | Địa chỉ khách sạn không khớp tên (ví dụ "Grand Hà Nội" nhưng địa chỉ tỉnh Khánh Hòa) | 5 | Chỉ thẩm mỹ |

## 4. Cách làm sạch để nạp được (giữ nguyên mọi "sự kiện" đã sinh)

Giữ nguyên: khách hàng, nhân viên, khách sạn, loại phòng, phòng; với phiếu đặt giữ nguyên mã, khách, nhân viên, ngày đặt, ngày nhận, ngày trả, trạng thái, loại phòng, số khách, đơn giá; giữ nguyên toàn bộ 100.000 dòng lịch sử.

Thay đổi hoặc bổ sung:

1. **Thêm cột còn thiếu** theo lược đồ V1: `hotels.hotel_code` (KS01 đến KS05), `hotels.city` (suy ra từ tên), `rooms.hotel_id` và `reservations.hotel_id` (suy ra từ loại phòng), `reservations.actual_checkin/actual_checkout` (suy ra: nhận 14:00 và trả 12:00 cho phiếu CHECKED_IN và COMPLETED).
2. **Trạng thái dòng đặt suy ra từ trạng thái phiếu**: CANCELLED và NO_SHOW sang `CANCELLED`; COMPLETED sang `COMPLETED`; còn lại `ACTIVE` (xử lý vấn đề 2).
3. **Gán lại phòng cụ thể** cho dòng `ACTIVE` bằng thuật toán tham lam theo ngày nhận: chọn phòng **cùng loại với dòng đặt** còn trống trong khoảng ngày (xử lý vấn đề 1 và 3). 13 dòng không còn phòng trống được để `room_id` rỗng (đặt theo loại phòng, gán phòng khi nhận phòng).
4. **Tạo `roles` và `accounts`**: một tài khoản cho mỗi nhân viên (vai trò theo cột `position`) và mỗi khách hàng, tên đăng nhập là email viết thường, mật khẩu đặt khi khởi động ứng dụng (BCrypt của mật khẩu demo). `account_id` của nhân viên trùng `employee_id` nên cột `changed_by` của lịch sử (mã nhân viên) khớp khóa ngoại.

**Không tạo ra** (nhóm chưa cung cấp): `payments`, `refunds`, `rate_plans`, `room_assignments`, `services`, `service_usages`, `reservation_guests`, `reservation_contacts`, `reservation_change_requests`, `incident_reports`, `handover_records`, `activity_logs`, `backup_records`. Vì chưa có `payments`, doanh thu và mọi phiếu đều ở trạng thái "chưa thanh toán"; muốn trả phòng phải bấm "Thu tiền" trước.

## 5. Đề nghị sửa bộ sinh dữ liệu (cho Vũ Xuân Trường)

1. Sinh phòng và loại phòng nhất quán: chọn loại phòng trước, rồi chọn phòng thuộc loại đó.
2. Sinh lần lượt theo từng phòng để không chồng lịch; trạng thái dòng đặt theo trạng thái phiếu.
3. Phiếu GROUP có từ 2 phòng trở lên; phiếu INDIVIDUAL đúng 1 phòng.
4. Lịch sử trạng thái đi theo máy trạng thái hợp lệ (PENDING, CONFIRMED, CHECKED_IN, COMPLETED hoặc nhánh huỷ) và kết thúc đúng trạng thái hiện tại của phiếu; ghi lý do có nghĩa.
5. Ngày đặt không trước ngày khách sạn được tạo; có một phần đặt phòng ở tương lai; trạng thái khớp với thời điểm hiện tại.
6. Sinh thêm `payments` cho phiếu CONFIRMED, CHECKED_IN, COMPLETED.
7. Xuất CSV UTF-8 (cột điện thoại, CCCD để dạng văn bản), không đưa bản XLSX vào repo.
