package com.hotelcore.service;

import com.hotelcore.exception.ApiException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Báo cáo cho Quản lý: doanh thu và công suất phòng. */
@Service
public class ReportService {

    private final JdbcTemplate jdbc;

    public ReportService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    private static void checkRange(LocalDate from, LocalDate to, int maxDays) {
        if (from == null || to == null || to.isBefore(from)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_RANGE", "Khoảng ngày không hợp lệ (ngày kết thúc phải từ ngày bắt đầu trở đi)");
        }
        if (ChronoUnit.DAYS.between(from, to) + 1 > maxDays) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "RANGE_TOO_LONG", "Chọn khoảng tối đa " + maxDays + " ngày");
        }
    }

    /**
     * Doanh thu ghi nhận = tiền phòng (không tính dòng đã hủy) + dịch vụ của các đơn ĐÃ HOÀN TẤT (trả phòng),
     * tính theo ngày trả phòng; "đã thu" = các khoản thanh toán thành công theo ngày thanh toán.
     */
    @Transactional(readOnly = true)
    public Map<String, Object> revenue(LocalDate from, LocalDate to, Long hotelId, String groupBy) {
        checkRange(from, to, 1100);
        String g = groupBy == null ? "day" : groupBy;
        String bucketRes;
        String bucketPay;
        switch (g) {
            case "day" -> {
                bucketRes = "to_char(res.d, 'YYYY-MM-DD')";
                bucketPay = "to_char(p.payment_time, 'YYYY-MM-DD')";
            }
            case "month" -> {
                bucketRes = "to_char(res.d, 'YYYY-MM')";
                bucketPay = "to_char(p.payment_time, 'YYYY-MM')";
            }
            case "hotel" -> {
                bucketRes = "h.hotel_name";
                bucketPay = "h.hotel_name";
            }
            default -> throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_GROUP", "groupBy chỉ nhận day, month hoặc hotel");
        }
        String hotelRes = hotelId == null ? "" : " AND r.hotel_id = ?";
        String hotelPay = hotelId == null ? "" : " AND r.hotel_id = ?";
        String sql = """
                WITH res AS (
                  SELECT r.reservation_id, r.hotel_id, COALESCE(r.actual_checkout::date, r.expected_checkout) AS d
                    FROM reservations r
                   WHERE r.reservation_status = 'COMPLETED'
                     AND COALESCE(r.actual_checkout::date, r.expected_checkout) BETWEEN ? AND ?""" + hotelRes + """

                ), room AS (
                  SELECT rr.reservation_id, SUM(rr.nightly_price * (rr.checkout_date - rr.checkin_date)) AS amt
                    FROM reservation_rooms rr JOIN res ON res.reservation_id = rr.reservation_id
                   WHERE rr.room_booking_status <> 'CANCELLED' GROUP BY rr.reservation_id
                ), svc AS (
                  SELECT rr.reservation_id, SUM(su.quantity * COALESCE(su.unit_price, 0)) AS amt
                    FROM service_usages su
                    JOIN reservation_rooms rr ON rr.reservation_room_id = su.reservation_room_id
                    JOIN res ON res.reservation_id = rr.reservation_id GROUP BY rr.reservation_id
                )
                SELECT %s AS bucket, COUNT(*) AS orders, COALESCE(SUM(room.amt), 0) AS room_revenue,
                       COALESCE(SUM(svc.amt), 0) AS service_revenue
                  FROM res JOIN hotels h ON h.hotel_id = res.hotel_id
                  LEFT JOIN room ON room.reservation_id = res.reservation_id
                  LEFT JOIN svc ON svc.reservation_id = res.reservation_id
                 GROUP BY 1 ORDER BY 1
                """.formatted(bucketRes);
        List<Object> args = new ArrayList<>(List.of(from, to));
        if (hotelId != null) {
            args.add(hotelId);
        }
        List<Map<String, Object>> rows = jdbc.queryForList(sql, args.toArray());

        String paySql = """
                SELECT %s AS bucket, SUM(p.amount) AS collected
                  FROM payments p
                  JOIN reservations r ON r.reservation_id = p.reservation_id
                  JOIN hotels h ON h.hotel_id = r.hotel_id
                 WHERE p.payment_status = 'SUCCESS' AND p.payment_time >= ? AND p.payment_time < ?""".formatted(bucketPay)
                + hotelPay + " GROUP BY 1";
        List<Object> pargs = new ArrayList<>(List.of(from.atStartOfDay(), to.plusDays(1).atStartOfDay()));
        if (hotelId != null) {
            pargs.add(hotelId);
        }
        Map<String, BigDecimal> collected = new LinkedHashMap<>();
        for (Map<String, Object> p : jdbc.queryForList(paySql, pargs.toArray())) {
            collected.put(String.valueOf(p.get("bucket")), (BigDecimal) p.get("collected"));
        }
        // kỳ chỉ có tiền thu (chưa có đơn hoàn tất) vẫn phải hiện ra
        Map<String, Map<String, Object>> byBucket = new LinkedHashMap<>();
        for (Map<String, Object> r : rows) {
            byBucket.put(String.valueOf(r.get("bucket")), r);
        }
        for (String b : collected.keySet()) {
            if (!byBucket.containsKey(b)) {
                Map<String, Object> r = new LinkedHashMap<>();
                r.put("bucket", b);
                r.put("orders", 0L);
                r.put("room_revenue", BigDecimal.ZERO);
                r.put("service_revenue", BigDecimal.ZERO);
                byBucket.put(b, r);
            }
        }
        List<Map<String, Object>> out = new ArrayList<>(byBucket.values());
        out.sort((x, y) -> String.valueOf(x.get("bucket")).compareTo(String.valueOf(y.get("bucket"))));
        BigDecimal totRoom = BigDecimal.ZERO;
        BigDecimal totSvc = BigDecimal.ZERO;
        BigDecimal totCol = BigDecimal.ZERO;
        long totOrders = 0;
        for (Map<String, Object> r : out) {
            BigDecimal room = (BigDecimal) r.get("room_revenue");
            BigDecimal svc = (BigDecimal) r.get("service_revenue");
            BigDecimal col = collected.getOrDefault(String.valueOf(r.get("bucket")), BigDecimal.ZERO);
            r.put("total_revenue", room.add(svc));
            r.put("collected", col);
            totRoom = totRoom.add(room);
            totSvc = totSvc.add(svc);
            totCol = totCol.add(col);
            totOrders += ((Number) r.get("orders")).longValue();
        }
        Map<String, Object> totals = new LinkedHashMap<>();
        totals.put("orders", totOrders);
        totals.put("room_revenue", totRoom);
        totals.put("service_revenue", totSvc);
        totals.put("total_revenue", totRoom.add(totSvc));
        totals.put("collected", totCol);
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("from", from.toString());
        res.put("to", to.toString());
        res.put("groupBy", g);
        res.put("hotelId", hotelId);
        res.put("rows", out);
        res.put("totals", totals);
        return res;
    }

    /** Công suất phòng = số đêm phòng có khách / (số phòng đang hoạt động x số ngày). */
    @Transactional(readOnly = true)
    public Map<String, Object> occupancy(LocalDate from, LocalDate to, Long hotelId) {
        checkRange(from, to, 366);
        long days = ChronoUnit.DAYS.between(from, to) + 1;
        String hotelCond = hotelId == null ? "" : " AND ro.hotel_id = ?";
        // tổng theo khách sạn
        List<Object> a1 = new ArrayList<>(List.of(to.plusDays(1), from, to.plusDays(1), from));
        if (hotelId != null) {
            a1.add(hotelId);
        }
        Map<Long, Long> occupied = new LinkedHashMap<>();
        for (Map<String, Object> r : jdbc.queryForList("""
                SELECT ro.hotel_id, SUM(GREATEST(0, LEAST(rr.checkout_date, ?::date) - GREATEST(rr.checkin_date, ?::date))) AS nights
                  FROM reservation_rooms rr JOIN rooms ro ON ro.room_id = rr.room_id
                 WHERE rr.room_booking_status IN ('ACTIVE', 'COMPLETED')
                   AND rr.checkin_date < ?::date AND rr.checkout_date > ?::date""" + hotelCond + " GROUP BY ro.hotel_id", a1.toArray())) {
            occupied.put(((Number) r.get("hotel_id")).longValue(), ((Number) r.get("nights")).longValue());
        }
        List<Object> a2 = new ArrayList<>();
        String hc = "";
        if (hotelId != null) {
            hc = " AND h.hotel_id = ?";
            a2.add(hotelId);
        }
        List<Map<String, Object>> hotels = new ArrayList<>();
        long totRooms = 0;
        long totOcc = 0;
        for (Map<String, Object> h : jdbc.queryForList("""
                SELECT h.hotel_id, h.hotel_name, COUNT(ro.room_id) AS rooms
                  FROM hotels h LEFT JOIN rooms ro ON ro.hotel_id = h.hotel_id AND ro.room_status <> 'INACTIVE'
                 WHERE 1 = 1""" + hc + " GROUP BY h.hotel_id, h.hotel_name ORDER BY h.hotel_id", a2.toArray())) {
            long id = ((Number) h.get("hotel_id")).longValue();
            long rooms = ((Number) h.get("rooms")).longValue();
            long occ = occupied.getOrDefault(id, 0L);
            long cap = rooms * days;
            h.put("occupied_nights", occ);
            h.put("capacity_nights", cap);
            h.put("rate", cap == 0 ? BigDecimal.ZERO
                    : BigDecimal.valueOf(occ * 100.0 / cap).setScale(1, RoundingMode.HALF_UP));
            totRooms += rooms;
            totOcc += occ;
            hotels.add(h);
        }
        // theo ngày
        List<Object> a3 = new ArrayList<>(List.of(from, to));
        String dayJoin = "";
        if (hotelId != null) {
            dayJoin = " AND ro.hotel_id = ?";
            a3.add(hotelId);
        }
        List<Map<String, Object>> daily = jdbc.queryForList("""
                SELECT to_char(d.d, 'YYYY-MM-DD') AS day, COUNT(DISTINCT ro.room_id) AS occupied
                  FROM generate_series(?::date, ?::date, interval '1 day') AS d(d)
                  LEFT JOIN reservation_rooms rr ON rr.room_booking_status IN ('ACTIVE', 'COMPLETED')
                       AND rr.room_id IS NOT NULL AND rr.checkin_date <= d.d AND rr.checkout_date > d.d
                  LEFT JOIN rooms ro ON ro.room_id = rr.room_id""" + dayJoin + " GROUP BY d.d ORDER BY d.d", a3.toArray());
        long cap = totRooms * days;
        Map<String, Object> totals = new LinkedHashMap<>();
        totals.put("rooms", totRooms);
        totals.put("days", days);
        totals.put("occupied_nights", totOcc);
        totals.put("capacity_nights", cap);
        totals.put("rate", cap == 0 ? BigDecimal.ZERO : BigDecimal.valueOf(totOcc * 100.0 / cap).setScale(1, RoundingMode.HALF_UP));
        Map<String, Object> res = new LinkedHashMap<>();
        res.put("from", from.toString());
        res.put("to", to.toString());
        res.put("hotels", hotels);
        res.put("daily", daily);
        res.put("totals", totals);
        return res;
    }
}
