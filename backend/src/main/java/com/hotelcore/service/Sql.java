package com.hotelcore.service;

/** Các câu SQL dùng cho truy vấn đọc (JdbcTemplate). Mọi tham số truyền qua dấu ?, không nối chuỗi dữ liệu người dùng. */
final class Sql {

    private Sql() {}

    private static final String LOGIN_BASE = """
            SELECT a.account_id, a.password_hash, a.account_status, r.role_name, a.customer_id, a.employee_id,
                   COALESCE(c.full_name, e.full_name) AS full_name
              FROM accounts a
              JOIN roles r ON r.role_id = a.role_id
              LEFT JOIN customers c ON c.customer_id = a.customer_id
              LEFT JOIN employees e ON e.employee_id = a.employee_id
            """;

    /** Đăng nhập đúng tên tài khoản (không phân biệt hoa thường). */
    static final String LOGIN = LOGIN_BASE + " WHERE lower(a.username) = lower(?)";

    /** Dạng viết tắt "tên@nhanvien": phần trước @ khớp tên tài khoản của Quản lý hoặc Lễ tân. */
    static final String LOGIN_ALIAS_STAFF = LOGIN_BASE
            + " WHERE split_part(lower(a.username), '@', 1) = lower(?) AND r.role_name IN ('MANAGER', 'RECEPTIONIST')";

    /** Dạng viết tắt "tên@quantri": phần trước @ khớp tên tài khoản Quản trị. */
    static final String LOGIN_ALIAS_ADMIN = LOGIN_BASE
            + " WHERE split_part(lower(a.username), '@', 1) = lower(?) AND r.role_name = 'ADMIN'";

    static final String HOTELS = """
            SELECT hotel_id, hotel_code, hotel_name, city
              FROM hotels WHERE hotel_status = 'ACTIVE' ORDER BY hotel_id
            """;

    static final String ROOM_TYPES = """
            SELECT type_name, MAX(capacity) AS capacity, MIN(base_price) AS price, MAX(description) AS description
              FROM room_types GROUP BY type_name ORDER BY MIN(base_price)
            """;

    /** Tất cả phòng kèm trạng thái hiển thị: MAINTENANCE, INACTIVE, OCCUPIED (đang ở), BOOKED (có đặt hiệu lực), FREE. */
    static final String ROOMS_ALL = """
            SELECT r.room_id, h.hotel_code, h.hotel_id, h.hotel_name, r.room_number, r.floor,
                   rt.type_name, rt.capacity, rt.base_price,
                   CASE WHEN r.room_status <> 'ACTIVE' THEN r.room_status
                        WHEN EXISTS (SELECT 1 FROM room_assignments ra
                                      WHERE ra.room_id = r.room_id AND ra.assigned_to IS NULL) THEN 'OCCUPIED'
                        WHEN EXISTS (SELECT 1 FROM reservation_rooms rr
                                      WHERE rr.room_id = r.room_id AND rr.room_booking_status = 'ACTIVE'
                                        AND rr.checkout_date > CURRENT_DATE) THEN 'BOOKED'
                        ELSE 'FREE' END AS display_status
              FROM rooms r
              JOIN hotels h ON h.hotel_id = r.hotel_id
              JOIN room_types rt ON rt.room_type_id = r.room_type_id
             ORDER BY h.hotel_id, r.room_number
            """;

    /** Phòng trống trong khoảng ngày. Tham số theo thứ tự: số khách, ngày trả, ngày nhận, [hotel_id], [tên loại phòng]. */
    static final String ROOMS_AVAILABLE = """
            SELECT r.room_id, h.hotel_code, h.hotel_id, h.hotel_name, r.room_number, r.floor,
                   rt.type_name, rt.capacity, rt.base_price, 'FREE' AS display_status
              FROM rooms r
              JOIN hotels h ON h.hotel_id = r.hotel_id AND h.hotel_status = 'ACTIVE'
              JOIN room_types rt ON rt.room_type_id = r.room_type_id
             WHERE r.room_status = 'ACTIVE' AND rt.capacity >= ?
               AND NOT EXISTS (SELECT 1 FROM reservation_rooms rr
                                WHERE rr.room_id = r.room_id AND rr.room_booking_status = 'ACTIVE'
                                  AND rr.checkin_date < ? AND rr.checkout_date > ?)
            """;
    static final String ROOMS_AVAILABLE_HOTEL = " AND r.hotel_id = ?";
    static final String ROOMS_AVAILABLE_TYPE = " AND rt.type_name = ?";
    static final String ROOMS_AVAILABLE_ORDER = " ORDER BY h.hotel_id, r.room_number";

    /** Danh sách phiếu đặt; thêm WHERE và ORDER BY phía sau. */
    static final String BOOKINGS = """
            SELECT r.reservation_id, r.reservation_code, r.reservation_status, r.expected_checkin, r.expected_checkout,
                   c.customer_id, c.full_name AS customer_name, h.hotel_id, h.hotel_name,
                   COALESCE((SELECT string_agg(COALESCE(h2.hotel_code || '-' || ro.room_number, rt.type_name),
                                               ', ' ORDER BY rr.reservation_room_id)
                               FROM reservation_rooms rr
                               JOIN room_types rt ON rt.room_type_id = rr.room_type_id
                               LEFT JOIN rooms ro ON ro.room_id = rr.room_id
                               LEFT JOIN hotels h2 ON h2.hotel_id = ro.hotel_id
                              WHERE rr.reservation_id = r.reservation_id), '') AS rooms_label,
                   COALESCE((SELECT SUM(rr.nightly_price * (rr.checkout_date - rr.checkin_date))
                               FROM reservation_rooms rr WHERE rr.reservation_id = r.reservation_id), 0) AS total_all,
                   COALESCE((SELECT SUM(rr.nightly_price * (rr.checkout_date - rr.checkin_date)
                                        + COALESCE((SELECT ROUND(SUM(su.quantity * COALESCE(su.unit_price, 0)), 0)
                                                      FROM service_usages su
                                                     WHERE su.reservation_room_id = rr.reservation_room_id), 0))
                               FROM reservation_rooms rr
                              WHERE rr.reservation_id = r.reservation_id AND rr.room_booking_status <> 'CANCELLED'), 0) AS payable,
                   COALESCE((SELECT SUM(p.amount) FROM payments p
                              WHERE p.reservation_id = r.reservation_id AND p.payment_status = 'SUCCESS'), 0) AS paid
              FROM reservations r
              JOIN customers c ON c.customer_id = r.customer_id
              JOIN hotels h ON h.hotel_id = r.hotel_id
            """;
    static final String BOOKINGS_BY_ID = " WHERE r.reservation_id = ?";
    static final String BOOKINGS_COND_CUSTOMER = "r.customer_id = ?";
    static final String BOOKINGS_COND_SEARCH = "(r.reservation_code ILIKE ? OR c.full_name ILIKE ?)";
    static final String BOOKINGS_COND_STATUS = "r.reservation_status = ?";
    static final String BOOKINGS_COND_FROM = "r.expected_checkin >= ?";
    static final String BOOKINGS_COND_TO = "r.expected_checkin <= ?";
    static final String BOOKINGS_ORDER = " ORDER BY r.reservation_id DESC";
    static final String LIMIT = " LIMIT ?";

    /** Danh sách khách hàng (có tìm kiếm và giới hạn số dòng vì bộ dữ liệu có hàng nghìn khách). */
    static final String CUSTOMERS = """
            SELECT c.customer_id, c.full_name, c.identity_number,
                   (SELECT h.hotel_name FROM reservations r JOIN hotels h ON h.hotel_id = r.hotel_id
                     WHERE r.customer_id = c.customer_id ORDER BY r.reservation_id DESC LIMIT 1) AS branch,
                   (SELECT string_agg(h.hotel_code || '-' || ro.room_number, ', ')
                      FROM reservation_rooms rr
                      JOIN reservations r ON r.reservation_id = rr.reservation_id
                      JOIN rooms ro ON ro.room_id = rr.room_id
                      JOIN hotels h ON h.hotel_id = ro.hotel_id
                     WHERE r.customer_id = c.customer_id AND rr.room_booking_status = 'ACTIVE'
                       AND r.reservation_status IN ('PENDING', 'CONFIRMED', 'CHECKED_IN')) AS rooms_label
              FROM customers c
            """;
    static final String CUSTOMERS_WHERE = " WHERE (c.full_name ILIKE ? OR c.email ILIKE ? OR c.identity_number LIKE ? OR ('KH' || lpad(c.customer_id::text, 2, '0')) ILIKE ?)";
    static final String CUSTOMERS_ORDER = " ORDER BY c.customer_id";

    static final String PENDING_COUNT = "SELECT COUNT(*) FROM reservations WHERE reservation_status = 'PENDING'";
    static final String REVENUE = "SELECT COALESCE(SUM(amount), 0) FROM payments WHERE payment_status = 'SUCCESS'";
    static final String BOOKINGS_PER_HOTEL = "SELECT hotel_id, COUNT(*) FROM reservations GROUP BY hotel_id";

    /** Phải thu = tiền phòng + dịch vụ phát sinh của các dòng phòng chưa hủy. */
    static final String PAYABLE = """
            SELECT COALESCE(SUM(rr.nightly_price * (rr.checkout_date - rr.checkin_date)
                                + COALESCE((SELECT ROUND(SUM(su.quantity * COALESCE(su.unit_price, 0)), 0)
                                              FROM service_usages su
                                             WHERE su.reservation_room_id = rr.reservation_room_id), 0)), 0)
              FROM reservation_rooms rr WHERE rr.reservation_id = ? AND rr.room_booking_status <> 'CANCELLED'
            """;
    static final String PAID = "SELECT COALESCE(SUM(amount), 0) FROM payments WHERE reservation_id = ? AND payment_status = 'SUCCESS'";

    static final String RATE_PLANS = """
            SELECT price, valid_from, valid_to FROM rate_plans
             WHERE room_type_id = ? AND plan_status = 'ACTIVE' AND valid_from <= ? AND valid_to >= ?
            """;

    static final String HISTORY_INSERT = """
            INSERT INTO reservation_status_history (reservation_id, old_status, new_status, changed_by, reason)
            VALUES (?, ?, ?, ?, ?)
            """;
    static final String ACTIVITY_INSERT = """
            INSERT INTO activity_logs (account_id, action, entity_type, entity_id, detail)
            VALUES (?, ?, ?, ?, ?::jsonb)
            """;
}
