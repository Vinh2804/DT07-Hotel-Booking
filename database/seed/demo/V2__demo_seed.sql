-- =====================================================================
-- HotelCore - Flyway V2: du lieu mau cho buoi demo (khop giao dien HotelCore)
-- 3 chi nhanh, 10 phong, 4 khach hang, 3 nhan vien, 5 phieu dat phong o cac trang thai khac nhau.
-- Mat khau tai khoan: de placeholder, ung dung se dat lai bang BCrypt khi khoi dong (xem DemoPasswordSeeder).
-- Day KHONG phai du lieu >= 10.000 ban ghi: bo du lieu lon do nhom sinh rieng (database/seed/).
-- =====================================================================

INSERT INTO roles (role_name, description) VALUES
 ('ADMIN',        'Quan tri he thong'),
 ('MANAGER',      'Quan ly khach san'),
 ('RECEPTIONIST', 'Le tan'),
 ('CUSTOMER',     'Khach hang');

INSERT INTO hotels (hotel_code, hotel_name, address, city, phone, email) VALUES
 ('HN', 'Chi nhánh Hà Nội',     '12 Phố Huế, Hai Bà Trưng',     'Hà Nội',    '0241234567', 'hanoi@hotelcore.vn'),
 ('DN', 'Chi nhánh Đà Nẵng',    '45 Võ Nguyên Giáp, Sơn Trà',   'Đà Nẵng',   '0236123456', 'danang@hotelcore.vn'),
 ('NT', 'Chi nhánh Nha Trang',  '18 Trần Phú, Lộc Thọ',         'Nha Trang', '0258123456', 'nhatrang@hotelcore.vn');

-- Loai phong theo tung chi nhanh (ten va gia khop giao dien)
INSERT INTO room_types (hotel_id, type_name, description, capacity, base_price)
SELECT h.hotel_id, v.type_name, v.descr, v.capacity, v.base_price
FROM (VALUES
  ('HN', 'Phòng Đơn',      '1 giường đơn',            1,  450000),
  ('HN', 'Phòng Đôi',      '1 giường đôi lớn',        2,  650000),
  ('HN', 'Phòng Gia đình', '2 giường',                4,  950000),
  ('HN', 'Suite',          'Phòng khách riêng',       2, 1650000),
  ('DN', 'Phòng Đơn',      '1 giường đơn',            1,  450000),
  ('DN', 'Phòng Đôi',      '1 giường đôi lớn',        2,  650000),
  ('DN', 'Suite',          'Phòng khách riêng',       2, 1650000),
  ('NT', 'Phòng Đơn',      '1 giường đơn',            1,  450000),
  ('NT', 'Phòng Đôi',      '1 giường đôi lớn',        2,  650000),
  ('NT', 'Phòng Gia đình', '2 giường',                4,  950000)
) AS v(hotel_code, type_name, descr, capacity, base_price)
JOIN hotels h ON h.hotel_code = v.hotel_code;

INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, room_status)
SELECT t.hotel_id, t.room_type_id, v.room_number, v.fl, v.st
FROM (VALUES
  ('HN', 'Phòng Đơn',      '201', 2, 'ACTIVE'),
  ('HN', 'Phòng Đôi',      '202', 2, 'ACTIVE'),
  ('HN', 'Suite',          '305', 3, 'ACTIVE'),
  ('HN', 'Phòng Gia đình', '110', 1, 'ACTIVE'),
  ('DN', 'Phòng Đôi',      '101', 1, 'ACTIVE'),
  ('DN', 'Phòng Đơn',      '102', 1, 'MAINTENANCE'),
  ('DN', 'Suite',          '210', 2, 'ACTIVE'),
  ('NT', 'Phòng Gia đình', '301', 3, 'ACTIVE'),
  ('NT', 'Phòng Đôi',      '302', 3, 'ACTIVE'),
  ('NT', 'Phòng Đơn',      '118', 1, 'ACTIVE')
) AS v(hotel_code, type_name, room_number, fl, st)
JOIN hotels h ON h.hotel_code = v.hotel_code
JOIN room_types t ON t.hotel_id = h.hotel_id AND t.type_name = v.type_name;

INSERT INTO services (hotel_id, service_name, description, unit, current_price)
SELECT h.hotel_id, v.service_name, v.descr, v.unit, v.price
FROM hotels h
CROSS JOIN (VALUES
  ('Ăn sáng',          'Buffet sáng',            'suất',  120000),
  ('Giặt ủi',          'Giặt ủi theo kg',        'kg',     40000),
  ('Đưa đón sân bay',  'Xe 4 chỗ một chiều',     'lượt',  350000)
) AS v(service_name, descr, unit, price);

-- Khach hang (so CCCD gia, chi hien 4 so cuoi tren giao dien)
INSERT INTO customers (full_name, phone, email, address, identity_number) VALUES
 ('Nguyễn Thị Lan',  '0912340781', 'lan.nguyen@demo.vn', 'Hà Nội',    '001099000781'),
 ('Trần Văn Hùng',   '0987650456', 'hung.tran@demo.vn',  'Đà Nẵng',   '048088000456'),
 ('Lê Minh Khang',   '0905550789', 'khang.le@demo.vn',   'Nha Trang', '056090000789'),
 ('Phạm Thu Hà',     '0933330234', 'ha.pham@demo.vn',    'Hà Nội',    '001095000234');

INSERT INTO employees (hotel_id, full_name, phone, email, position, hire_date) VALUES
 (NULL, 'Nguyễn Quản Trị', '0900000001', 'admin@hotelcore.vn',  'Quản trị hệ thống', DATE '2025-01-02'),
 (NULL, 'Trần Quản Lý',    '0900000002', 'quanly@hotelcore.vn', 'Quản lý khách sạn', DATE '2025-01-02'),
 ((SELECT hotel_id FROM hotels WHERE hotel_code = 'HN'), 'Lê Lễ Tân', '0900000003', 'letan.hn@hotelcore.vn', 'Lễ tân', DATE '2025-03-01');

INSERT INTO accounts (role_id, customer_id, employee_id, username, password_hash)
SELECT r.role_id, c.customer_id, NULL, c.email, 'DEMO_PASSWORD_PLACEHOLDER'
FROM customers c JOIN roles r ON r.role_name = 'CUSTOMER';

INSERT INTO accounts (role_id, customer_id, employee_id, username, password_hash)
SELECT r.role_id, NULL, e.employee_id, e.email, 'DEMO_PASSWORD_PLACEHOLDER'
FROM employees e
JOIN roles r ON r.role_name = CASE e.email
    WHEN 'admin@hotelcore.vn'  THEN 'ADMIN'
    WHEN 'quanly@hotelcore.vn' THEN 'MANAGER'
    ELSE 'RECEPTIONIST' END;

-- 5 phieu dat phong khop du lieu mau cua giao dien (dat theo phong cu the)
INSERT INTO reservations (hotel_id, customer_id, employee_id, reservation_code, booking_type, booking_date,
                          expected_checkin, expected_checkout, reservation_status, special_request, actual_checkin, actual_checkout)
SELECT h.hotel_id, c.customer_id, NULL, v.code, 'INDIVIDUAL', v.booked, v.cin, v.cout, v.st, v.req, v.acin, v.acout
FROM (VALUES
  ('DP1001', 'NT', 'khang.le@demo.vn',   TIMESTAMP '2026-12-10 09:00', DATE '2026-12-18', DATE '2026-12-21', 'CHECKED_IN', 'Tầng cao, yên tĩnh', TIMESTAMP '2026-12-18 14:10', NULL::timestamp),
  ('DP1002', 'HN', 'lan.nguyen@demo.vn', TIMESTAMP '2026-12-15 10:30', DATE '2026-12-22', DATE '2026-12-24', 'CONFIRMED',  NULL,                 NULL::timestamp,        NULL::timestamp),
  ('DP1003', 'DN', 'hung.tran@demo.vn',  TIMESTAMP '2026-10-25 08:15', DATE '2026-11-02', DATE '2026-11-04', 'COMPLETED',  NULL,                 TIMESTAMP '2026-11-02 14:00', TIMESTAMP '2026-11-04 11:30'),
  ('DP1004', 'HN', 'ha.pham@demo.vn',    TIMESTAMP '2026-12-20 16:45', DATE '2026-12-25', DATE '2026-12-27', 'PENDING',    'Giường đôi',         NULL::timestamp,        NULL::timestamp),
  ('DP1005', 'NT', 'khang.le@demo.vn',   TIMESTAMP '2026-10-01 11:00', DATE '2026-10-10', DATE '2026-10-11', 'CANCELLED',  NULL,                 NULL::timestamp,        NULL::timestamp)
) AS v(code, hotel_code, email, booked, cin, cout, st, req, acin, acout)
JOIN hotels h ON h.hotel_code = v.hotel_code
JOIN customers c ON c.email = v.email;

INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count, nightly_price, checkin_date, checkout_date, room_booking_status)
SELECT rs.reservation_id, rt.room_type_id, ro.room_id, v.guests, rt.base_price, rs.expected_checkin, rs.expected_checkout, v.st
FROM (VALUES
  ('DP1001', 'NT', '302', 2, 'ACTIVE'),
  ('DP1002', 'HN', '305', 2, 'ACTIVE'),
  ('DP1003', 'DN', '210', 2, 'COMPLETED'),
  ('DP1004', 'HN', '202', 2, 'ACTIVE'),
  ('DP1005', 'NT', '118', 1, 'CANCELLED')
) AS v(code, hotel_code, room_number, guests, st)
JOIN reservations rs ON rs.reservation_code = v.code
JOIN hotels h ON h.hotel_code = v.hotel_code
JOIN rooms ro ON ro.hotel_id = h.hotel_id AND ro.room_number = v.room_number
JOIN room_types rt ON rt.room_type_id = ro.room_type_id;

-- Phan phong thuc te: DP1001 dang o (assigned_to rong), DP1003 da tra phong
INSERT INTO room_assignments (reservation_room_id, room_id, assigned_from, assigned_to, assigned_by, assignment_note)
SELECT rr.reservation_room_id, rr.room_id, v.af, v.at, (SELECT employee_id FROM employees WHERE email = 'letan.hn@hotelcore.vn'), v.note
FROM (VALUES
  ('DP1001', TIMESTAMP '2026-12-18 14:10', NULL::timestamp,        'Nhận phòng đúng giờ'),
  ('DP1003', TIMESTAMP '2026-11-02 14:00', TIMESTAMP '2026-11-04 11:30', 'Đã trả phòng')
) AS v(code, af, at, note)
JOIN reservations rs ON rs.reservation_code = v.code
JOIN reservation_rooms rr ON rr.reservation_id = rs.reservation_id;

-- Thanh toan: DP1001 va DP1003 da thu du; DP1002, DP1004 chua thu
INSERT INTO payments (reservation_id, employee_id, payment_code, amount, payment_method, payment_type, payment_status, payment_time, note)
SELECT rs.reservation_id, NULL, v.pcode, v.amount, v.method, 'ROOM_PAYMENT', 'SUCCESS', v.ptime, 'Thanh toán đủ'
FROM (VALUES
  ('DP1001', 'PAY-DP1001-1', 1950000, 'CASH',     TIMESTAMP '2026-12-18 14:20'),
  ('DP1003', 'PAY-DP1003-1', 3300000, 'TRANSFER', TIMESTAMP '2026-11-04 11:20')
) AS v(code, pcode, amount, method, ptime)
JOIN reservations rs ON rs.reservation_code = v.code;

-- Lich su trang thai (chi them, khong sua/xoa)
INSERT INTO reservation_status_history (reservation_id, old_status, new_status, changed_at, reason)
SELECT rs.reservation_id, v.old_st, v.new_st, v.at, v.reason
FROM (VALUES
  ('DP1001', NULL,        'PENDING',    TIMESTAMP '2026-12-10 09:00', 'Tạo phiếu đặt'),
  ('DP1001', 'PENDING',   'CONFIRMED',  TIMESTAMP '2026-12-10 09:30', 'Xác nhận'),
  ('DP1001', 'CONFIRMED', 'CHECKED_IN', TIMESTAMP '2026-12-18 14:10', 'Nhận phòng'),
  ('DP1002', NULL,        'PENDING',    TIMESTAMP '2026-12-15 10:30', 'Tạo phiếu đặt'),
  ('DP1002', 'PENDING',   'CONFIRMED',  TIMESTAMP '2026-12-15 11:00', 'Xác nhận'),
  ('DP1003', NULL,        'PENDING',    TIMESTAMP '2026-10-25 08:15', 'Tạo phiếu đặt'),
  ('DP1003', 'PENDING',   'CONFIRMED',  TIMESTAMP '2026-10-25 08:40', 'Xác nhận'),
  ('DP1003', 'CONFIRMED', 'CHECKED_IN', TIMESTAMP '2026-11-02 14:00', 'Nhận phòng'),
  ('DP1003', 'CHECKED_IN','COMPLETED',  TIMESTAMP '2026-11-04 11:30', 'Trả phòng'),
  ('DP1004', NULL,        'PENDING',    TIMESTAMP '2026-12-20 16:45', 'Tạo phiếu đặt'),
  ('DP1005', NULL,        'PENDING',    TIMESTAMP '2026-10-01 11:00', 'Tạo phiếu đặt'),
  ('DP1005', 'PENDING',   'CANCELLED',  TIMESTAMP '2026-10-02 09:00', 'Khách yêu cầu hủy')
) AS v(code, old_st, new_st, at, reason)
JOIN reservations rs ON rs.reservation_code = v.code;
