package com.hotelcore.service;

import com.hotelcore.exception.ApiException;
import com.hotelcore.security.Session;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Lễ tân: ghi nhận dịch vụ phát sinh trong thời gian khách đang ở và xem hóa đơn (tiền phòng + dịch vụ). */
@Service
public class StayService {

    private final JdbcTemplate jdbc;
    private final QueryService queryService;
    private final SystemService system;

    public StayService(JdbcTemplate jdbc, QueryService queryService, SystemService system) {
        this.jdbc = jdbc;
        this.queryService = queryService;
        this.system = system;
    }

    private Map<String, Object> lockReservation(Long id) {
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT reservation_id, reservation_code, reservation_status, hotel_id FROM reservations WHERE reservation_id = ? FOR UPDATE", id);
        if (rows.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "RESERVATION_NOT_FOUND", "Không tìm thấy phiếu đặt " + id);
        }
        return rows.get(0);
    }

    private static void mustBeCheckedIn(Map<String, Object> r) {
        if (!"CHECKED_IN".equals(r.get("reservation_status"))) {
            throw new ApiException(HttpStatus.CONFLICT, "INVALID_STATUS",
                    "Chỉ ghi nhận hoặc sửa dịch vụ khi khách đang ở (phiếu đã nhận phòng, chưa trả phòng)");
        }
    }

    /** Thêm dịch vụ cho một dòng phòng của phiếu đang ở; đơn giá lấy theo giá hiện hành của dịch vụ. */
    @Transactional
    public Map<String, Object> addService(Session session, Long reservationId, Long serviceId, Integer quantity,
                                          String note, Long reservationRoomId) {
        if (serviceId == null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "FIELD_REQUIRED", "Chọn dịch vụ");
        }
        if (quantity == null || quantity < 1 || quantity > 99) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_QUANTITY", "Số lượng phải là số nguyên từ 1 đến 99");
        }
        Map<String, Object> res = lockReservation(reservationId);
        mustBeCheckedIn(res);

        List<Map<String, Object>> lines = jdbc.queryForList("""
                SELECT rr.reservation_room_id FROM reservation_rooms rr
                 WHERE rr.reservation_id = ? AND rr.room_booking_status = 'ACTIVE' ORDER BY rr.reservation_room_id
                """, reservationId);
        if (lines.isEmpty()) {
            throw new ApiException(HttpStatus.CONFLICT, "NO_ACTIVE_ROOM", "Phiếu không còn phòng đang hiệu lực");
        }
        Long lineId;
        if (reservationRoomId == null) {
            if (lines.size() > 1) {
                throw new ApiException(HttpStatus.BAD_REQUEST, "ROOM_REQUIRED", "Phiếu có nhiều phòng, hãy chọn phòng dùng dịch vụ");
            }
            lineId = ((Number) lines.get(0).get("reservation_room_id")).longValue();
        } else {
            boolean ok = lines.stream().anyMatch(l -> ((Number) l.get("reservation_room_id")).longValue() == reservationRoomId);
            if (!ok) {
                throw new ApiException(HttpStatus.NOT_FOUND, "RESERVATION_ROOM_NOT_FOUND", "Phòng này không thuộc phiếu hoặc đã bị hủy");
            }
            lineId = reservationRoomId;
        }

        List<Map<String, Object>> svc = jdbc.queryForList(
                "SELECT service_id, hotel_id, service_name, current_price, service_status FROM services WHERE service_id = ?", serviceId);
        if (svc.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "SERVICE_NOT_FOUND", "Không tìm thấy dịch vụ " + serviceId);
        }
        Map<String, Object> s = svc.get(0);
        if (!"ACTIVE".equals(s.get("service_status"))) {
            throw new ApiException(HttpStatus.CONFLICT, "SERVICE_INACTIVE", "Dịch vụ đang ngừng cung cấp");
        }
        if (((Number) s.get("hotel_id")).longValue() != ((Number) res.get("hotel_id")).longValue()) {
            throw new ApiException(HttpStatus.CONFLICT, "SERVICE_OTHER_HOTEL", "Dịch vụ này thuộc khách sạn khác");
        }
        Long usageId = jdbc.queryForObject("""
                INSERT INTO service_usages (reservation_room_id, service_id, employee_id, quantity, unit_price, note)
                VALUES (?, ?, ?, ?, ?, ?) RETURNING usage_id
                """, Long.class, lineId, serviceId, session.employeeId(), quantity, s.get("current_price"),
                note == null || note.isBlank() ? null : note.trim());
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("reservation", res.get("reservation_code"));
        d.put("service", s.get("service_name"));
        d.put("quantity", quantity);
        system.log(session, "SERVICE_ADD", "RESERVATION", reservationId, d);
        Map<String, Object> out = bill(reservationId);
        out.put("usageId", usageId);
        return out;
    }

    /** Xóa một dòng dịch vụ ghi nhầm; không cho xóa nếu khách đã trả nhiều hơn tổng tiền mới. */
    @Transactional
    public Map<String, Object> removeService(Session session, Long reservationId, Long usageId) {
        Map<String, Object> res = lockReservation(reservationId);
        mustBeCheckedIn(res);
        List<Map<String, Object>> u = jdbc.queryForList("""
                SELECT su.usage_id, su.quantity, su.unit_price, s.service_name
                  FROM service_usages su
                  JOIN reservation_rooms rr ON rr.reservation_room_id = su.reservation_room_id
                  JOIN services s ON s.service_id = su.service_id
                 WHERE su.usage_id = ? AND rr.reservation_id = ?
                """, usageId, reservationId);
        if (u.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "USAGE_NOT_FOUND", "Không tìm thấy dòng dịch vụ " + usageId + " trong phiếu này");
        }
        BigDecimal amount = ((BigDecimal) u.get(0).get("quantity")).multiply((BigDecimal) u.get(0).get("unit_price"));
        BigDecimal newPayable = queryService.payable(reservationId).subtract(amount);
        if (queryService.paid(reservationId).compareTo(newPayable) > 0) {
            throw new ApiException(HttpStatus.CONFLICT, "ALREADY_PAID",
                    "Khách đã thanh toán nhiều hơn tổng tiền sau khi xóa dịch vụ này; cần hoàn tiền trước");
        }
        jdbc.update("DELETE FROM service_usages WHERE usage_id = ?", usageId);
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("reservation", res.get("reservation_code"));
        d.put("service", u.get(0).get("service_name"));
        system.log(session, "SERVICE_REMOVE", "RESERVATION", reservationId, d);
        return bill(reservationId);
    }

    /** Hóa đơn: tiền phòng theo từng phòng, dịch vụ phát sinh, tổng, đã thu, còn phải thu. */
    @Transactional(readOnly = true)
    public Map<String, Object> bill(Long reservationId) {
        List<Map<String, Object>> head = jdbc.queryForList("""
                SELECT r.reservation_id, r.reservation_code, r.reservation_status, c.full_name AS customer_name, h.hotel_name, h.hotel_id
                  FROM reservations r JOIN customers c ON c.customer_id = r.customer_id JOIN hotels h ON h.hotel_id = r.hotel_id
                 WHERE r.reservation_id = ?
                """, reservationId);
        if (head.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "RESERVATION_NOT_FOUND", "Không tìm thấy phiếu đặt " + reservationId);
        }
        Map<String, Object> out = new LinkedHashMap<>(head.get(0));
        List<Map<String, Object>> rooms = jdbc.queryForList("""
                SELECT rr.reservation_room_id, COALESCE(h.hotel_code || '-' || ro.room_number, rt.type_name) AS room_label,
                       rt.type_name, rr.checkin_date::text AS checkin, rr.checkout_date::text AS checkout,
                       (rr.checkout_date - rr.checkin_date) AS nights, rr.nightly_price, rr.room_booking_status,
                       rr.nightly_price * (rr.checkout_date - rr.checkin_date) AS amount
                  FROM reservation_rooms rr
                  JOIN room_types rt ON rt.room_type_id = rr.room_type_id
                  LEFT JOIN rooms ro ON ro.room_id = rr.room_id
                  LEFT JOIN hotels h ON h.hotel_id = ro.hotel_id
                 WHERE rr.reservation_id = ? AND rr.room_booking_status <> 'CANCELLED'
                 ORDER BY rr.reservation_room_id
                """, reservationId);
        List<Map<String, Object>> services = jdbc.queryForList("""
                SELECT su.usage_id, su.reservation_room_id, COALESCE(h.hotel_code || '-' || ro.room_number, rt.type_name) AS room_label,
                       s.service_name, s.unit, su.quantity, su.unit_price, ROUND(su.quantity * COALESCE(su.unit_price, 0), 0) AS amount,
                       to_char(su.usage_time, 'YYYY-MM-DD HH24:MI') AS usage_time, su.note, e.full_name AS employee
                  FROM service_usages su
                  JOIN reservation_rooms rr ON rr.reservation_room_id = su.reservation_room_id
                  JOIN room_types rt ON rt.room_type_id = rr.room_type_id
                  JOIN services s ON s.service_id = su.service_id
                  LEFT JOIN rooms ro ON ro.room_id = rr.room_id
                  LEFT JOIN hotels h ON h.hotel_id = ro.hotel_id
                  LEFT JOIN employees e ON e.employee_id = su.employee_id
                 WHERE rr.reservation_id = ? AND rr.room_booking_status <> 'CANCELLED'
                 ORDER BY su.usage_time, su.usage_id
                """, reservationId);
        BigDecimal roomTotal = BigDecimal.ZERO;
        for (Map<String, Object> r : rooms) {
            roomTotal = roomTotal.add((BigDecimal) r.get("amount"));
        }
        BigDecimal serviceTotal = BigDecimal.ZERO;
        for (Map<String, Object> r : services) {
            serviceTotal = serviceTotal.add((BigDecimal) r.get("amount"));
        }
        BigDecimal total = roomTotal.add(serviceTotal);
        BigDecimal paid = queryService.paid(reservationId);
        out.put("rooms", new ArrayList<>(rooms));
        out.put("services", new ArrayList<>(services));
        out.put("roomTotal", roomTotal);
        out.put("serviceTotal", serviceTotal);
        out.put("total", total);
        out.put("paid", paid);
        out.put("due", total.subtract(paid).max(BigDecimal.ZERO));
        return out;
    }
}
