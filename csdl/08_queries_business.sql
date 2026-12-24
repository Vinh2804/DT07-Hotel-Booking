-- =====================================================================
-- 08_queries_business.sql
-- 24+ truy vấn nghiệp vụ theo UC-01..UC-23 + báo cáo
-- Giả định seed data (file 12) đã load
-- =====================================================================

-- ---------------------------------------------------------------------
-- UC-01 — Đăng ký tài khoản
-- ---------------------------------------------------------------------
-- Q01: Danh sách khách hàng mới đăng ký trong 30 ngày
SELECT customer_id, full_name, phone, email, created_at
  FROM customers
 WHERE created_at >= CURRENT_DATE - INTERVAL '30 days'
 ORDER BY created_at DESC;

-- Q02: Kiểm tra trùng email/phone khi đăng ký (BR04)
SELECT 'email' AS field, email AS value FROM customers WHERE lower(email) = lower('an@example.com')
UNION ALL
SELECT 'phone', phone FROM customers WHERE phone = '+84901234567';

-- Q03: Tài khoản kèm vai trò và chủ sở hữu
SELECT a.account_id, a.username, r.role_name, a.account_status,
       COALESCE(c.full_name, e.full_name) AS owner_name,
       CASE WHEN a.customer_id IS NOT NULL THEN 'CUSTOMER'
            WHEN a.employee_id IS NOT NULL THEN 'EMPLOYEE' END AS owner_type
  FROM accounts a
  JOIN roles r USING (role_id)
  LEFT JOIN customers c USING (customer_id)
  LEFT JOIN employees e USING (employee_id)
 ORDER BY a.account_id;

-- ---------------------------------------------------------------------
-- UC-02 — Đăng nhập (kiểm tra trạng thái tài khoản)
-- ---------------------------------------------------------------------
-- Q04: Xác thực đăng nhập (thay 'cust_an' bằng username thực tế)
SELECT account_id, username, password_hash, account_status, role_id
  FROM accounts
 WHERE username = 'cust_an' AND account_status = 'ACTIVE';

-- ---------------------------------------------------------------------
-- UC-03 — Tìm phòng trống
-- ---------------------------------------------------------------------
-- Q05: Tìm phòng trống theo khoảng ngày (HN01, Đôi, 2 khách)
SELECT * FROM fn_available_rooms(
    CURRENT_DATE + 1,
    CURRENT_DATE + 3,
    (SELECT hotel_id FROM hotels WHERE hotel_code = 'HN01'),
    (SELECT room_type_id FROM room_types rt
      JOIN hotels h USING (hotel_id)
     WHERE h.hotel_code = 'HN01' AND rt.type_name = 'Đôi'),
    2);

-- Q06: Tìm phòng trống toàn hệ thống (không filter)
SELECT hotel_id, room_number, type_name, capacity, price
  FROM fn_available_rooms(CURRENT_DATE + 1, CURRENT_DATE + 3);

-- ---------------------------------------------------------------------
-- UC-04 — Đặt phòng & UC-08 — Xem lịch sử
-- ---------------------------------------------------------------------
-- Q07: Danh sách đơn của 1 khách hàng
SELECT r.reservation_id, r.reservation_code, h.hotel_name,
       r.reservation_status, r.expected_checkin, r.expected_checkout,
       r.booking_date
  FROM reservations r
  JOIN hotels h USING (hotel_id)
  JOIN customers c USING (customer_id)
 WHERE c.email = 'an@example.com'
 ORDER BY r.booking_date DESC;

-- Q08: Chi tiết đầy đủ 1 đơn
SELECT r.reservation_id, r.reservation_code, r.reservation_status,
       c.full_name AS customer, c.phone, c.email,
       h.hotel_name, h.address,
       e.full_name AS staff,
       r.expected_checkin, r.expected_checkout,
       r.actual_checkin, r.actual_checkout,
       r.special_request
  FROM reservations r
  JOIN customers c USING (customer_id)
  JOIN hotels h USING (hotel_id)
  LEFT JOIN employees e USING (employee_id)
 WHERE r.reservation_code = 'RSV00000001';

-- Q09: Chi tiết phòng đặt + tổng tiền từng phòng
SELECT rr.reservation_room_id, rt.type_name, rm.room_number,
       rr.guest_count, rr.nightly_price,
       rr.checkin_date, rr.checkout_date,
       (rr.checkout_date - rr.checkin_date) AS nights,
       rr.nightly_price * (rr.checkout_date - rr.checkin_date) AS room_total,
       rr.room_booking_status
  FROM reservation_rooms rr
  JOIN room_types rt USING (room_type_id)
  LEFT JOIN rooms rm USING (room_id)
  JOIN reservations r USING (reservation_id)
 WHERE r.reservation_code = 'RSV00000004'  -- đơn GROUP
 ORDER BY rr.reservation_room_id;

-- ---------------------------------------------------------------------
-- UC-05 — Hủy đặt phòng
-- ---------------------------------------------------------------------
-- Q10: Các đơn có thể hủy (PENDING, CONFIRMED)
SELECT reservation_id, reservation_code, reservation_status,
       expected_checkin, customer_id
  FROM reservations
 WHERE reservation_status IN ('PENDING','CONFIRMED')
   AND expected_checkin > CURRENT_DATE
 ORDER BY expected_checkin;

-- Q11: Lịch sử trạng thái của 1 đơn (audit)
SELECT h.history_id, h.old_status, h.new_status,
       h.changed_at, h.reason,
       COALESCE(a.username, '(system)') AS changed_by
  FROM reservation_status_history h
  LEFT JOIN accounts a ON a.account_id = h.changed_by   -- ✅ dùng changed_by
 WHERE h.reservation_id = (
       SELECT reservation_id FROM reservations WHERE reservation_code = 'RSV00000005'
   )
 ORDER BY h.changed_at;

-- ---------------------------------------------------------------------
-- UC-06 — Thay đổi ngày đặt phòng
-- ---------------------------------------------------------------------
-- Q12: Các đơn có yêu cầu thay đổi đang chờ xử lý
SELECT rcr.request_id, rcr.request_type, rcr.request_status,
       r.reservation_code, rt.type_name, rm.room_number,
       rcr.old_checkout, rcr.requested_checkout,
       rcr.old_room_id, rcr.proposed_room_id,
       rcr.price_difference, rcr.customer_notified,
       rcr.request_time
  FROM reservation_change_requests rcr
  JOIN reservation_rooms rr USING (reservation_room_id)
  JOIN reservations r USING (reservation_id)
  JOIN room_types rt ON rt.room_type_id = rr.room_type_id
  LEFT JOIN rooms rm ON rm.room_id = rr.room_id
 WHERE rcr.request_status IN ('PENDING','PROPOSED')
 ORDER BY rcr.request_time;

-- ---------------------------------------------------------------------
-- UC-07 — Thanh toán
-- ---------------------------------------------------------------------
-- Q13: Danh sách giao dịch thanh toán của 1 đơn
SELECT p.payment_id, p.payment_code, p.amount, p.payment_method,
       p.payment_type, p.payment_status, p.payment_time,
       COALESCE(e.full_name, '(online)') AS staff
  FROM payments p
  LEFT JOIN employees e USING (employee_id)
  JOIN reservations r USING (reservation_id)
 WHERE r.reservation_code = 'RSV00000001'
 ORDER BY p.payment_time;

-- Q14: Tổng hợp thanh toán theo trạng thái
SELECT payment_status, payment_type,
       COUNT(*) AS transactions,
       SUM(amount) AS total_amount
  FROM payments
 GROUP BY payment_status, payment_type
 ORDER BY payment_status, payment_type;

-- Q15: Giao dịch SUCCESS nhưng chưa được tổng hợp (kiểm tra)
SELECT p.payment_id, p.payment_code, p.amount,
       r.reservation_code, r.reservation_status
  FROM payments p
  JOIN reservations r USING (reservation_id)
 WHERE p.payment_status = 'SUCCESS'
   AND p.payment_type <> 'OTHER'
   AND r.reservation_status = 'CANCELLED';

-- ---------------------------------------------------------------------
-- UC-09 — Check-in
-- ---------------------------------------------------------------------
-- Q16: Đơn có thể check-in hôm nay
SELECT r.reservation_id, r.reservation_code, c.full_name AS customer,
       r.expected_checkin, rr.room_id, rm.room_number,
       (SELECT COUNT(*) FROM reservation_guests rg
         WHERE rg.reservation_room_id = rr.reservation_room_id
           AND rg.identity_number IS NOT NULL) AS verified_guests
  FROM reservations r
  JOIN customers c USING (customer_id)
  JOIN reservation_rooms rr USING (reservation_id)
  LEFT JOIN rooms rm USING (room_id)
 WHERE r.reservation_status = 'CONFIRMED'
   AND r.expected_checkin = CURRENT_DATE
   AND rr.room_booking_status = 'ACTIVE'
 ORDER BY r.expected_checkin;

-- ---------------------------------------------------------------------
-- UC-10 — Check-out & UC-12 — Xác nhận thanh toán
-- ---------------------------------------------------------------------
-- Q17: Hóa đơn tổng hợp 1 đơn
SELECT reservation_id, reservation_code,
       room_total, service_total, grand_total,
       paid_amount, refunded_amount, balance_due
  FROM v_reservation_bill
 WHERE reservation_id = 1;

-- Q18: Đơn đang CHECKED_IN với công nợ
SELECT v.reservation_id, v.reservation_code,
       v.grand_total, v.paid_amount, v.balance_due,
       r.actual_checkin
  FROM v_reservation_bill v
  JOIN reservations r USING (reservation_id)
 WHERE r.reservation_status = 'CHECKED_IN'
 ORDER BY v.balance_due DESC;

-- ---------------------------------------------------------------------
-- UC-11 — Thêm dịch vụ
-- ---------------------------------------------------------------------
-- Q19: Dịch vụ đã sử dụng của 1 phòng đặt
SELECT su.usage_id, s.service_name, su.quantity, su.unit_price,
       su.quantity * su.unit_price AS line_total,
       su.usage_time, e.full_name AS recorded_by
  FROM service_usages su
  JOIN services s USING (service_id)
  LEFT JOIN employees e USING (employee_id)
 WHERE su.reservation_room_id = 1
 ORDER BY su.usage_time;

-- Q20: Top dịch vụ theo doanh thu
SELECT s.service_name, h.hotel_name,
       COUNT(su.usage_id) AS usage_count,
       SUM(su.quantity) AS total_qty,
       SUM(su.quantity * su.unit_price) AS revenue
  FROM service_usages su
  JOIN services s USING (service_id)
  JOIN hotels h ON h.hotel_id = s.hotel_id
 GROUP BY s.service_name, h.hotel_name
 ORDER BY revenue DESC;

-- ---------------------------------------------------------------------
-- UC-13 đến UC-16 — Quản lý danh mục
-- ---------------------------------------------------------------------
-- Q21: Sơ đồ phòng theo khách sạn (loại + số lượng + giá)
SELECT h.hotel_name, rt.type_name,
       rt.capacity, rt.base_price,
       COUNT(r.room_id) FILTER (WHERE r.room_status = 'ACTIVE') AS active_rooms,
       COUNT(r.room_id) FILTER (WHERE r.room_status = 'MAINTENANCE') AS maint_rooms,
       COUNT(r.room_id) FILTER (WHERE r.room_status = 'INACTIVE') AS inactive_rooms
  FROM room_types rt
  JOIN hotels h USING (hotel_id)
  LEFT JOIN rooms r USING (room_type_id)
 GROUP BY h.hotel_name, rt.type_name, rt.capacity, rt.base_price
 ORDER BY h.hotel_name, rt.capacity;

-- Q22: Bảng giá hiện hành
SELECT rp.plan_name, rt.type_name, h.hotel_name,
       rp.price, rp.valid_from, rp.valid_to, rp.plan_status
  FROM rate_plans rp
  JOIN room_types rt USING (room_type_id)
  JOIN hotels h USING (hotel_id)
 WHERE CURRENT_DATE BETWEEN rp.valid_from AND rp.valid_to
    OR rp.plan_status = 'ACTIVE'
 ORDER BY h.hotel_name, rt.type_name, rp.valid_from;

-- ---------------------------------------------------------------------
-- UC-17 — Báo cáo doanh thu
-- ---------------------------------------------------------------------
-- Q23: Doanh thu theo tháng & khách sạn
SELECT h.hotel_name,
       date_trunc('month', p.payment_time)::date AS period,
       SUM(p.amount) FILTER (WHERE p.payment_type = 'DEPOSIT') AS deposit,
       SUM(p.amount) FILTER (WHERE p.payment_type = 'ROOM_PAYMENT') AS room,
       SUM(p.amount) FILTER (WHERE p.payment_type = 'SERVICE_PAYMENT') AS service,
       SUM(p.amount) AS total_paid
  FROM payments p
  JOIN reservations r USING (reservation_id)
  JOIN hotels h USING (hotel_id)
 WHERE p.payment_status = 'SUCCESS'
 GROUP BY h.hotel_name, date_trunc('month', p.payment_time)
 ORDER BY period DESC, h.hotel_name;

-- Q24: Doanh thu theo ngày (dùng function)
-- Q24: Doanh thu theo ngày (dùng function)
SELECT * FROM fn_revenue_report(
    (SELECT hotel_id FROM hotels WHERE hotel_code = 'HN01'),
    CURRENT_DATE - 30,          -- ✅ integer - DATE = DATE
    CURRENT_DATE
);

-- Q25: Top 5 khách hàng chi tiêu nhiều nhất
SELECT c.full_name, c.email,
       COUNT(DISTINCT r.reservation_id) AS n_bookings,
       SUM(vb.paid_amount) AS total_spent
  FROM customers c
  JOIN reservations r USING (customer_id)
  JOIN v_reservation_bill vb USING (reservation_id)
 GROUP BY c.full_name, c.email
 ORDER BY total_spent DESC
 LIMIT 5;

-- ---------------------------------------------------------------------
-- UC-18 — Báo cáo công suất phòng
-- ---------------------------------------------------------------------
-- Q26: Công suất 7 ngày tới
SELECT * FROM fn_occupancy_report(
    (SELECT hotel_id FROM hotels WHERE hotel_code = 'HN01'),
    CURRENT_DATE,
    CURRENT_DATE + 7
);

-- Q27: Công suất trung bình theo tháng
WITH daily AS (
    SELECT d::date AS day,
           (SELECT count(*) FROM reservation_rooms rr
              JOIN reservations r USING (reservation_id)
             WHERE r.hotel_id = 1
               AND rr.room_booking_status IN ('ACTIVE','COMPLETED')
               AND d::date >= rr.checkin_date
               AND d::date <  rr.checkout_date) AS used_rooms,
           (SELECT count(*) FROM rooms WHERE hotel_id = 1 AND room_status = 'ACTIVE') AS total_rooms
      FROM generate_series(CURRENT_DATE - INTERVAL '90 days',
                           CURRENT_DATE, interval '1 day') d
)
SELECT date_trunc('month', day)::date AS period,
       ROUND(AVG(used_rooms::numeric / NULLIF(total_rooms,0) * 100), 2) AS avg_occupancy_pct
  FROM daily
 GROUP BY date_trunc('month', day)
 ORDER BY period DESC;

-- ---------------------------------------------------------------------
-- UC-19 — UC-20 — Quản lý tài khoản & phân quyền
-- ---------------------------------------------------------------------
-- Q28: Đếm tài khoản theo vai trò
SELECT r.role_name,
       COUNT(*) AS total_accounts,
       COUNT(*) FILTER (WHERE a.account_status = 'ACTIVE') AS active,
       COUNT(*) FILTER (WHERE a.account_status = 'LOCKED') AS locked
  FROM accounts a
  JOIN roles r USING (role_id)
 GROUP BY r.role_name;

-- Q29: Kiểm tra tài khoản có vi phạm BR62 (không thể xảy ra nếu trigger đúng)
SELECT account_id, username, role_id, customer_id, employee_id
  FROM accounts a
  JOIN roles r USING (role_id)
 WHERE (r.role_name = 'CUSTOMER' AND a.customer_id IS NULL)
    OR (r.role_name <> 'CUSTOMER' AND a.employee_id IS NULL);

-- ---------------------------------------------------------------------
-- UC-21 — UC-22 — Backup / Restore
-- ---------------------------------------------------------------------
-- Q30: Lịch sử backup
SELECT backup_id, backup_code, backup_type,
       backup_status, file_size,
       started_at,                               
       finished_at, restored_at,
       created_by, restored_by
  FROM backup_records
 ORDER BY started_at DESC;

-- Q31: Backup có thể restore (chỉ SUCCESS)
SELECT backup_id, backup_code, backup_type,
       file_size, checksum, finished_at
  FROM backup_records
 WHERE backup_status = 'SUCCESS' AND restored_at IS NULL
 ORDER BY finished_at DESC;

-- ---------------------------------------------------------------------
-- UC-23 — Nhật ký hoạt động
-- ---------------------------------------------------------------------
-- Q32: Nhật ký hoạt động gần đây
SELECT l.log_id, l.created_at, l.action, l.entity_type, l.entity_id,
       l.detail, l.ip_address,
       COALESCE(a.username, '(system)') AS user
  FROM activity_logs l
  LEFT JOIN accounts a USING (account_id)
 ORDER BY l.created_at DESC
 LIMIT 50;

-- Q33: Hoạt động theo tài khoản trong 7 ngày
SELECT a.username, r.role_name,
       COUNT(*) AS action_count,
       MAX(l.created_at) AS last_action
  FROM activity_logs l
  JOIN accounts a USING (account_id)
  JOIN roles r USING (role_id)
 WHERE l.created_at >= CURRENT_DATE - INTERVAL '7 days'
 GROUP BY a.username, r.role_name
 ORDER BY action_count DESC;

-- ---------------------------------------------------------------------
-- Trạng thái vận hành (dashboard)
-- ---------------------------------------------------------------------
-- Q34: Dashboard — trạng thái đơn hôm nay
SELECT reservation_status, COUNT(*) AS count
  FROM reservations
 WHERE expected_checkin = CURRENT_DATE
    OR expected_checkout = CURRENT_DATE
    OR actual_checkin::date = CURRENT_DATE
    OR actual_checkout::date = CURRENT_DATE
 GROUP BY reservation_status
 ORDER BY reservation_status;

-- Q35: Phòng có sự cố chưa xử lý
SELECT r.room_id, r.room_number, h.hotel_name,
       COUNT(ir.incident_id) AS open_incidents,
       STRING_AGG(ir.incident_type || ':' || ir.description, ' | ')
         AS incident_summary
  FROM rooms r
  JOIN hotels h USING (hotel_id)
  JOIN reservation_rooms rr ON rr.room_id = r.room_id
  JOIN incident_reports ir ON ir.reservation_room_id = rr.reservation_room_id
 WHERE ir.incident_status IN ('OPEN','IN_PROGRESS')
 GROUP BY r.room_id, r.room_number, h.hotel_name;

-- Q36: Phiếu bàn giao chưa nhận
SELECT h.handover_id, r.reservation_code,
       e1.full_name AS handed_by, e2.full_name AS received_by,
       h.handover_time, h.note
  FROM handover_records h
  JOIN reservations r USING (reservation_id)
  JOIN employees e1 ON e1.employee_id = h.handed_by
  LEFT JOIN employees e2 ON e2.employee_id = h.received_by
 WHERE h.handover_status = 'PENDING'
 ORDER BY h.handover_time;

-- ---------------------------------------------------------------------
-- Truy vấn kiểm soát chất lượng (data integrity checks)
-- ---------------------------------------------------------------------
-- Q37: Đơn có room không cùng khách sạn (không thể xảy ra nếu trigger đúng)
SELECT rr.reservation_room_id, rr.reservation_id,
       r.hotel_id AS res_hotel, rm.hotel_id AS room_hotel
  FROM reservation_rooms rr
  JOIN reservations r USING (reservation_id)
  JOIN rooms rm ON rm.room_id = rr.room_id
 WHERE rm.hotel_id <> r.hotel_id;

-- Q38: Phòng đang MAINTENANCE/INACTIVE nhưng có booking ACTIVE
SELECT rr.reservation_room_id, rr.room_id, rm.room_number, rm.room_status,
       rr.checkin_date, rr.checkout_date
  FROM reservation_rooms rr
  JOIN rooms rm ON rm.room_id = rr.room_id
 WHERE rr.room_booking_status = 'ACTIVE'
   AND rm.room_status <> 'ACTIVE';

-- Q39: Công nợ âm (khách trả thừa)
SELECT reservation_id, reservation_code, balance_due,
       grand_total, paid_amount, refunded_amount
  FROM v_reservation_bill
 WHERE balance_due < 0;

-- Q40: Đơn COMPLETED nhưng chưa có payment đủ
SELECT r.reservation_id, r.reservation_code,
       vb.grand_total, vb.paid_amount, vb.balance_due
  FROM reservations r
  JOIN v_reservation_bill vb USING (reservation_id)
 WHERE r.reservation_status = 'COMPLETED'
   AND vb.balance_due > 0;