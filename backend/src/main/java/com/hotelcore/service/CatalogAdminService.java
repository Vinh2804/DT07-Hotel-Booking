package com.hotelcore.service;

import com.hotelcore.exception.ApiException;
import com.hotelcore.security.Session;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Danh mục khách sạn, loại phòng, phòng, bảng giá và dịch vụ. Xem: Quản lý và Lễ tân; sửa: chỉ Quản lý (Permissions). */
@Service
public class CatalogAdminService {

    private final JdbcTemplate jdbc;
    private final SystemService system;

    public CatalogAdminService(JdbcTemplate jdbc, SystemService system) {
        this.jdbc = jdbc;
        this.system = system;
    }

    private static ApiException bad(String code, String message) {
        return new ApiException(HttpStatus.BAD_REQUEST, code, message);
    }

    private static String req(String v, String field) {
        if (v == null || v.isBlank()) {
            throw bad("FIELD_REQUIRED", "Thiếu thông tin: " + field);
        }
        return v.trim();
    }

    private static String opt(String v) {
        return v == null || v.isBlank() ? null : v.trim();
    }

    private void audit(Session session, String action, String type, Long id, Map<String, Object> detail) {
        system.log(session, action, type, id, detail);
    }

    // ------------------------------------------------------------------ KHÁCH SẠN
    @Transactional(readOnly = true)
    public List<Map<String, Object>> hotels() {
        return jdbc.queryForList("""
                SELECT h.hotel_id, h.hotel_code, h.hotel_name, h.address, h.city, h.phone, h.email, h.hotel_status,
                       (SELECT COUNT(*) FROM rooms r WHERE r.hotel_id = h.hotel_id) AS rooms,
                       (SELECT COUNT(*) FROM room_types t WHERE t.hotel_id = h.hotel_id) AS room_types
                  FROM hotels h ORDER BY h.hotel_id
                """);
    }

    @Transactional
    public List<Map<String, Object>> createHotel(Session session, Map<String, String> b) {
        String code = req(b.get("code"), "mã khách sạn").toUpperCase();
        Long id = jdbc.queryForObject("""
                INSERT INTO hotels (hotel_code, hotel_name, address, city, phone, email)
                VALUES (?, ?, ?, ?, ?, ?) RETURNING hotel_id
                """, Long.class, code, req(b.get("name"), "tên khách sạn"), opt(b.get("address")), opt(b.get("city")),
                opt(b.get("phone")), opt(b.get("email")));
        audit(session, "HOTEL_CREATE", "HOTEL", id, Map.of("code", code));
        return hotels();
    }

    @Transactional
    public List<Map<String, Object>> updateHotel(Session session, Long id, Map<String, String> b) {
        String status = b.get("status") == null || b.get("status").isBlank() ? "ACTIVE" : b.get("status").trim();
        if (!"ACTIVE".equals(status) && !"INACTIVE".equals(status)) {
            throw bad("INVALID_STATUS", "Trạng thái chỉ là ACTIVE hoặc INACTIVE");
        }
        int n = jdbc.update("""
                UPDATE hotels SET hotel_name = ?, address = ?, city = ?, phone = ?, email = ?, hotel_status = ? WHERE hotel_id = ?
                """, req(b.get("name"), "tên khách sạn"), opt(b.get("address")), opt(b.get("city")), opt(b.get("phone")),
                opt(b.get("email")), status, id);
        if (n == 0) {
            throw new ApiException(HttpStatus.NOT_FOUND, "HOTEL_NOT_FOUND", "Không tìm thấy khách sạn " + id);
        }
        audit(session, "HOTEL_UPDATE", "HOTEL", id, Map.of("status", status));
        return hotels();
    }

    // ------------------------------------------------------------------ LOẠI PHÒNG
    @Transactional(readOnly = true)
    public List<Map<String, Object>> roomTypes(Long hotelId) {
        String sql = """
                SELECT t.room_type_id, t.hotel_id, h.hotel_name, t.type_name, t.description, t.capacity, t.base_price,
                       (SELECT COUNT(*) FROM rooms r WHERE r.room_type_id = t.room_type_id) AS rooms
                  FROM room_types t JOIN hotels h ON h.hotel_id = t.hotel_id
                """ + (hotelId == null ? "" : " WHERE t.hotel_id = ?") + " ORDER BY t.hotel_id, t.base_price";
        return hotelId == null ? jdbc.queryForList(sql) : jdbc.queryForList(sql, hotelId);
    }

    private static int capacity(Map<String, String> b) {
        try {
            int c = Integer.parseInt(req(b.get("capacity"), "sức chứa"));
            if (c < 1 || c > 20) {
                throw bad("INVALID_CAPACITY", "Sức chứa từ 1 đến 20 khách");
            }
            return c;
        } catch (NumberFormatException e) {
            throw bad("INVALID_CAPACITY", "Sức chứa phải là số nguyên");
        }
    }

    private static BigDecimal money(String v, String field) {
        try {
            BigDecimal p = new BigDecimal(req(v, field));
            if (p.signum() <= 0 || p.scale() > 0 && p.stripTrailingZeros().scale() > 0) {
                throw bad("INVALID_PRICE", field + " phải là số tiền nguyên dương (đồng)");
            }
            return p.setScale(0);
        } catch (NumberFormatException e) {
            throw bad("INVALID_PRICE", field + " phải là số");
        }
    }

    @Transactional
    public List<Map<String, Object>> createRoomType(Session session, Map<String, String> b) {
        Long hotelId = Long.valueOf(req(b.get("hotelId"), "khách sạn"));
        Long id = jdbc.queryForObject("""
                INSERT INTO room_types (hotel_id, type_name, description, capacity, base_price)
                VALUES (?, ?, ?, ?, ?) RETURNING room_type_id
                """, Long.class, hotelId, req(b.get("name"), "tên loại phòng"), opt(b.get("description")), capacity(b),
                money(b.get("basePrice"), "giá cơ bản"));
        audit(session, "ROOM_TYPE_CREATE", "ROOM_TYPE", id, Map.of("name", b.get("name")));
        return roomTypes(hotelId);
    }

    @Transactional
    public List<Map<String, Object>> updateRoomType(Session session, Long id, Map<String, String> b) {
        List<Long> hotel = jdbc.queryForList("SELECT hotel_id FROM room_types WHERE room_type_id = ?", Long.class, id);
        if (hotel.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "ROOM_TYPE_NOT_FOUND", "Không tìm thấy loại phòng " + id);
        }
        jdbc.update("UPDATE room_types SET type_name = ?, description = ?, capacity = ?, base_price = ? WHERE room_type_id = ?",
                req(b.get("name"), "tên loại phòng"), opt(b.get("description")), capacity(b), money(b.get("basePrice"), "giá cơ bản"), id);
        audit(session, "ROOM_TYPE_UPDATE", "ROOM_TYPE", id, Map.of("name", b.get("name")));
        return roomTypes(hotel.get(0));
    }

    // ------------------------------------------------------------------ PHÒNG
    @Transactional
    public Map<String, Object> createRoom(Session session, Map<String, String> b) {
        Long hotelId = Long.valueOf(req(b.get("hotelId"), "khách sạn"));
        Long typeId = Long.valueOf(req(b.get("roomTypeId"), "loại phòng"));
        String number = req(b.get("roomNumber"), "số phòng");
        Long id = jdbc.queryForObject("""
                INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, note) VALUES (?, ?, ?, ?, ?) RETURNING room_id
                """, Long.class, hotelId, typeId, number, b.get("floor") == null || b.get("floor").isBlank() ? null : Integer.valueOf(b.get("floor").trim()),
                opt(b.get("note")));
        audit(session, "ROOM_CREATE", "ROOM", id, Map.of("roomNumber", number));
        return Map.of("roomId", id);
    }

    @Transactional
    public Map<String, Object> updateRoom(Session session, Long id, Map<String, String> b) {
        String status = b.get("status") == null || b.get("status").isBlank() ? "ACTIVE" : b.get("status").trim();
        if (!List.of("ACTIVE", "MAINTENANCE", "INACTIVE").contains(status)) {
            throw bad("INVALID_STATUS", "Trạng thái phòng chỉ là ACTIVE, MAINTENANCE hoặc INACTIVE");
        }
        if (!"ACTIVE".equals(status)) {
            Integer open = jdbc.queryForObject("SELECT COUNT(*) FROM room_assignments WHERE room_id = ? AND assigned_to IS NULL", Integer.class, id);
            if (open != null && open > 0) {
                throw new ApiException(HttpStatus.CONFLICT, "ROOM_OCCUPIED", "Phòng đang có khách, không thể đổi sang bảo trì hoặc ngừng hoạt động");
            }
        }
        Integer floor;
        try {
            floor = b.get("floor") == null || b.get("floor").isBlank() ? null : Integer.valueOf(b.get("floor").trim());
        } catch (NumberFormatException e) {
            throw bad("INVALID_FLOOR", "Tầng phải là số nguyên");
        }
        // không gửi "note" thì giữ nguyên ghi chú cũ
        boolean hasNote = b.containsKey("note");
        int n = jdbc.update("""
                UPDATE rooms SET room_type_id = ?, room_number = ?, floor = ?, note = CASE WHEN ? THEN ? ELSE note END, room_status = ?
                 WHERE room_id = ?
                """, Long.valueOf(req(b.get("roomTypeId"), "loại phòng")), req(b.get("roomNumber"), "số phòng"), floor,
                hasNote, opt(b.get("note")), status, id);
        if (n == 0) {
            throw new ApiException(HttpStatus.NOT_FOUND, "ROOM_NOT_FOUND", "Không tìm thấy phòng " + id);
        }
        audit(session, "ROOM_UPDATE", "ROOM", id, Map.of("status", status));
        return Map.of("roomId", id);
    }

    // ------------------------------------------------------------------ BẢNG GIÁ
    @Transactional(readOnly = true)
    public List<Map<String, Object>> ratePlans(Long roomTypeId) {
        String sql = """
                SELECT p.rate_plan_id, p.room_type_id, t.hotel_id, t.type_name, h.hotel_name, p.plan_name, p.price,
                       p.valid_from::text AS valid_from, p.valid_to::text AS valid_to, p.plan_status, t.base_price
                  FROM rate_plans p JOIN room_types t ON t.room_type_id = p.room_type_id JOIN hotels h ON h.hotel_id = t.hotel_id
                """ + (roomTypeId == null ? "" : " WHERE p.room_type_id = ?") + " ORDER BY p.valid_from DESC, p.rate_plan_id DESC";
        return roomTypeId == null ? jdbc.queryForList(sql) : jdbc.queryForList(sql, roomTypeId);
    }

    private static LocalDate date(String v, String field) {
        try {
            return LocalDate.parse(req(v, field));
        } catch (java.time.format.DateTimeParseException e) {
            throw bad("INVALID_DATE", field + " phải có dạng yyyy-MM-dd");
        }
    }

    @Transactional
    public List<Map<String, Object>> createRatePlan(Session session, Map<String, String> b) {
        LocalDate from = date(b.get("validFrom"), "ngày bắt đầu");
        LocalDate to = date(b.get("validTo"), "ngày kết thúc");
        if (to.isBefore(from)) {
            throw bad("INVALID_DATES", "Ngày kết thúc phải từ ngày bắt đầu trở đi");
        }
        Long typeId = Long.valueOf(req(b.get("roomTypeId"), "loại phòng"));
        Long id = jdbc.queryForObject("""
                INSERT INTO rate_plans (room_type_id, plan_name, price, valid_from, valid_to) VALUES (?, ?, ?, ?, ?) RETURNING rate_plan_id
                """, Long.class, typeId, req(b.get("planName"), "tên bảng giá"), money(b.get("price"), "giá"), from, to);
        audit(session, "RATE_PLAN_CREATE", "RATE_PLAN", id, Map.of("from", from.toString(), "to", to.toString()));
        return ratePlans(typeId);
    }

    @Transactional
    public List<Map<String, Object>> updateRatePlan(Session session, Long id, Map<String, String> b) {
        List<Long> t = jdbc.queryForList("SELECT room_type_id FROM rate_plans WHERE rate_plan_id = ?", Long.class, id);
        if (t.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "RATE_PLAN_NOT_FOUND", "Không tìm thấy bảng giá " + id);
        }
        LocalDate from = date(b.get("validFrom"), "ngày bắt đầu");
        LocalDate to = date(b.get("validTo"), "ngày kết thúc");
        if (to.isBefore(from)) {
            throw bad("INVALID_DATES", "Ngày kết thúc phải từ ngày bắt đầu trở đi");
        }
        String status = b.get("status") == null || b.get("status").isBlank() ? "ACTIVE" : b.get("status").trim();
        if (!"ACTIVE".equals(status) && !"INACTIVE".equals(status)) {
            throw bad("INVALID_STATUS", "Trạng thái chỉ là ACTIVE hoặc INACTIVE");
        }
        jdbc.update("UPDATE rate_plans SET plan_name = ?, price = ?, valid_from = ?, valid_to = ?, plan_status = ? WHERE rate_plan_id = ?",
                req(b.get("planName"), "tên bảng giá"), money(b.get("price"), "giá"), from, to, status, id);
        audit(session, "RATE_PLAN_UPDATE", "RATE_PLAN", id, Map.of("status", status));
        return ratePlans(t.get(0));
    }

    // ------------------------------------------------------------------ DỊCH VỤ (danh mục, chỉ xem)
    @Transactional(readOnly = true)
    public List<Map<String, Object>> services(Long hotelId) {
        List<Object> args = new ArrayList<>();
        String sql = """
                SELECT s.service_id, s.hotel_id, h.hotel_name, s.service_name, s.description, s.unit, s.current_price, s.service_status
                  FROM services s JOIN hotels h ON h.hotel_id = s.hotel_id
                """;
        if (hotelId != null) {
            sql += " WHERE s.hotel_id = ?";
            args.add(hotelId);
        }
        return jdbc.queryForList(sql + " ORDER BY s.hotel_id, s.service_name", args.toArray());
    }
}
