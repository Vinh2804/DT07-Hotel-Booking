# API HotelCore

Địa chỉ gốc `http://localhost:8080`. Dữ liệu JSON, ngày dạng `yyyy-MM-dd`. Mọi đường dẫn `/api/**` (trừ đăng nhập) cần tiêu đề `Authorization: Bearer <token>`. Đường dẫn `/api/admin/**` chỉ dành cho nhân viên (ADMIN, MANAGER, RECEPTIONIST).

| Phương thức và đường dẫn | Quyền | Mô tả |
|---|---|---|
| `POST /api/auth/login` | công khai | Body `{username, password, portal}` với `portal` là `khach` hoặc `admin`. Trả `{token, role, fullName, customerId, employeeId}` |
| `POST /api/auth/logout` | đăng nhập | Huỷ phiên |
| `GET /api/catalog/hotels` | đăng nhập | Danh sách chi nhánh |
| `GET /api/catalog/room-types` | đăng nhập | Hạng phòng (tên, sức chứa, giá thấp nhất, mô tả) |
| `GET /api/rooms/available?checkin&checkout&guests&hotelId&type` | đăng nhập | Phòng trống trong khoảng [checkin, checkout) |
| `POST /api/bookings` | đăng nhập | Body `{roomId, checkin, checkout, guests, specialRequest, customerId?}`. `customerId` chỉ nhân viên dùng. Trả 201 và phiếu đặt |
| `GET /api/bookings/mine` | khách | Phiếu đặt của khách đang đăng nhập |
| `POST /api/bookings/{id}/cancel` | khách (của mình) hoặc nhân viên | Body `{reason}` tuỳ chọn; chỉ khi Chờ xác nhận hoặc Đã xác nhận; tự tạo yêu cầu hoàn tiền cho khoản đã thu |
| `GET /api/admin/overview` | nhân viên | KPI, thống kê theo chi nhánh, 5 phiếu gần nhất |
| `GET /api/admin/rooms` | nhân viên | Tất cả phòng và trạng thái: FREE, BOOKED, OCCUPIED, MAINTENANCE, INACTIVE |
| `POST /api/admin/rooms/{id}/status` | nhân viên | Body `{status}`: ACTIVE, MAINTENANCE, INACTIVE |
| `GET /api/admin/customers` | nhân viên | Khách hàng (che số CCCD) |
| `GET /api/admin/bookings` | nhân viên | Tất cả phiếu đặt |
| `POST /api/admin/bookings/{id}/confirm` | nhân viên | PENDING → CONFIRMED |
| `POST /api/admin/bookings/{id}/check-in` | nhân viên | CONFIRMED → CHECKED_IN, ghi `room_assignments` |
| `POST /api/admin/bookings/{id}/pay` | nhân viên | Thu tiền (mặc định đúng số còn thiếu); body `{amount, method}` tuỳ chọn |
| `POST /api/admin/bookings/{id}/check-out` | nhân viên | CHECKED_IN → COMPLETED, chỉ khi đã thu đủ |

## Lỗi

Mọi lỗi trả `{code, message, timestamp}`.

| Mã HTTP | `code` | Tình huống |
|---|---|---|
| 400 | `VALIDATION_ERROR`, `INVALID_DATES`, `CHECKIN_IN_PAST`, `GUESTS_EXCEED_CAPACITY` | Dữ liệu vào sai |
| 401 | `BAD_CREDENTIALS`, `UNAUTHORIZED` | Sai mật khẩu; chưa đăng nhập hoặc phiên hết hạn |
| 403 | `FORBIDDEN`, `WRONG_PORTAL`, `ACCOUNT_LOCKED` | Không đủ quyền; đăng nhập sai tab; tài khoản bị khoá |
| 404 | `*_NOT_FOUND` | Không thấy dữ liệu |
| 409 | `ROOM_ALREADY_BOOKED` | Exclusion Constraint từ chối: phòng đã có người đặt hoặc đang có khách |
| 409 | `INVALID_STATUS`, `UNPAID_BALANCE`, `OVERPAYMENT`, `ROOM_OCCUPIED`, `ROOM_NOT_AVAILABLE` | Sai trạng thái nghiệp vụ |
