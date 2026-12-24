package com.hotelcore.service;

import com.hotelcore.dto.BookingDto;
import com.hotelcore.dto.BranchStat;
import com.hotelcore.dto.CustomerDto;
import com.hotelcore.dto.HotelDto;
import com.hotelcore.dto.OverviewDto;
import com.hotelcore.dto.RoomDto;
import com.hotelcore.dto.RoomTypeDto;
import com.hotelcore.exception.ApiException;
import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Các truy vấn đọc (JdbcTemplate) phục vụ giao diện web. Ghi dữ liệu nằm trong BookingService (JPA). */
@Service
public class QueryService {

    /** Tài khoản đọc từ CSDL khi đăng nhập. */
    public record AccountRow(Long accountId, String passwordHash, String status, String role,
                             Long customerId, Long employeeId, String fullName) {
    }

    private final JdbcTemplate jdbc;

    public QueryService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public static final String ALIAS_STAFF = "@nhanvien";
    public static final String ALIAS_ADMIN = "@quantri";

    /**
     * Tìm tài khoản đăng nhập. Chấp nhận tên tài khoản đầy đủ (khach1@gmail.com, nv2@hoteldt07.vn...) hoặc dạng viết tắt:
     * "nv2@nhanvien" (Quản lý hoặc Lễ tân) và "nv1@quantri" (Quản trị). Dạng viết tắt chỉ khớp đúng một tài khoản
     * có vai trò tương ứng; vai trò thật của tài khoản luôn do cơ sở dữ liệu quyết định, không lấy từ phần đuôi.
     */
    public AccountRow findAccount(String username) {
        AccountRow exact = lookup(Sql.LOGIN, username);
        if (exact != null) {
            return exact;
        }
        String u = username.toLowerCase(Locale.ROOT);
        if (u.endsWith(ALIAS_STAFF)) {
            return lookup(Sql.LOGIN_ALIAS_STAFF, u.substring(0, u.length() - ALIAS_STAFF.length()));
        }
        if (u.endsWith(ALIAS_ADMIN)) {
            return lookup(Sql.LOGIN_ALIAS_ADMIN, u.substring(0, u.length() - ALIAS_ADMIN.length()));
        }
        return null;
    }

    /** Trả về tài khoản khi đúng một dòng khớp; không có hoặc nhiều hơn một thì coi như không tìm thấy. */
    private AccountRow lookup(String sql, String key) {
        if (key.isBlank()) {
            return null;
        }
        List<Map<String, Object>> rows = jdbc.queryForList(sql, key);
        if (rows.size() != 1) {
            return null;
        }
        Map<String, Object> r = rows.get(0);
        return new AccountRow(((Number) r.get("account_id")).longValue(), (String) r.get("password_hash"), (String) r.get("account_status"),
                (String) r.get("role_name"), r.get("customer_id") == null ? null : ((Number) r.get("customer_id")).longValue(),
                r.get("employee_id") == null ? null : ((Number) r.get("employee_id")).longValue(), (String) r.get("full_name"));
    }

    @Transactional(readOnly = true)
    public List<HotelDto> hotels() {
        return jdbc.query(Sql.HOTELS, (rs, i) -> new HotelDto(rs.getLong("hotel_id"), rs.getString("hotel_code"),
                rs.getString("hotel_name"), rs.getString("city")));
    }

    @Transactional(readOnly = true)
    public List<RoomTypeDto> roomTypes() {
        return jdbc.query(Sql.ROOM_TYPES, (rs, i) -> new RoomTypeDto(rs.getString("type_name"), rs.getInt("capacity"),
                rs.getBigDecimal("price"), rs.getString("description")));
    }

    private RoomDto mapRoom(ResultSet rs) throws SQLException {
        Object floor = rs.getObject("floor");
        return new RoomDto(rs.getLong("room_id"), rs.getString("hotel_code") + "-" + rs.getString("room_number"),
                rs.getLong("hotel_id"), rs.getString("hotel_name"), rs.getString("room_number"),
                floor == null ? null : ((Number) floor).intValue(), rs.getString("type_name"), rs.getInt("capacity"),
                rs.getBigDecimal("base_price"), rs.getString("display_status"));
    }

    @Transactional(readOnly = true)
    public List<RoomDto> rooms() {
        return jdbc.query(Sql.ROOMS_ALL, (rs, i) -> mapRoom(rs));
    }

    @Transactional(readOnly = true)
    public List<RoomDto> availableRooms(LocalDate checkin, LocalDate checkout, int guests, Long hotelId, String typeName) {
        if (checkin == null || checkout == null || !checkout.isAfter(checkin)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_DATES", "Ngày trả phải sau ngày nhận (tối thiểu 1 đêm)");
        }
        StringBuilder sql = new StringBuilder(Sql.ROOMS_AVAILABLE);
        List<Object> params = new ArrayList<>();
        params.add(Math.max(1, guests));
        params.add(checkout);
        params.add(checkin);
        if (hotelId != null) {
            sql.append(Sql.ROOMS_AVAILABLE_HOTEL);
            params.add(hotelId);
        }
        if (typeName != null && !typeName.isBlank()) {
            sql.append(Sql.ROOMS_AVAILABLE_TYPE);
            params.add(typeName);
        }
        sql.append(Sql.ROOMS_AVAILABLE_ORDER);
        return jdbc.query(sql.toString(), (rs, i) -> mapRoom(rs), params.toArray());
    }

    private BookingDto mapBooking(ResultSet rs) throws SQLException {
        BigDecimal payable = rs.getBigDecimal("payable");
        BigDecimal paid = rs.getBigDecimal("paid");
        String status = rs.getString("reservation_status");
        return new BookingDto(rs.getLong("reservation_id"), rs.getString("reservation_code"), rs.getLong("customer_id"),
                rs.getString("customer_name"), rs.getLong("hotel_id"), rs.getString("hotel_name"),
                rs.getString("rooms_label"), rs.getObject("expected_checkin", LocalDate.class),
                rs.getObject("expected_checkout", LocalDate.class), rs.getBigDecimal("total_all"), payable, paid,
                status, paymentStatus(status, payable, paid));
    }

    /** NONE (đơn hủy), PAID, PARTIAL hoặc UNPAID. */
    static String paymentStatus(String reservationStatus, BigDecimal payable, BigDecimal paid) {
        if ("CANCELLED".equals(reservationStatus) || payable.signum() == 0) {
            return "NONE";
        }
        if (paid.compareTo(payable) >= 0) {
            return "PAID";
        }
        return paid.signum() > 0 ? "PARTIAL" : "UNPAID";
    }

    /** Danh sách phiếu đặt mới nhất trước; lọc theo khách hàng và/hoặc từ khóa (mã phiếu, tên khách); giới hạn số dòng. */
    @Transactional(readOnly = true)
    public List<BookingDto> bookings(Long customerId, String q, int limit) {
        return bookings(customerId, q, null, null, null, limit);
    }

    /** Như trên, thêm lọc theo trạng thái và khoảng ngày nhận phòng dự kiến [from, to]. */
    @Transactional(readOnly = true)
    public List<BookingDto> bookings(Long customerId, String q, String status, LocalDate from, LocalDate to, int limit) {
        StringBuilder sql = new StringBuilder(Sql.BOOKINGS);
        List<Object> params = new ArrayList<>();
        String sep = " WHERE ";
        if (customerId != null) {
            sql.append(sep).append(Sql.BOOKINGS_COND_CUSTOMER);
            params.add(customerId);
            sep = " AND ";
        }
        if (q != null && !q.isBlank()) {
            String like = "%" + q.trim() + "%";
            sql.append(sep).append(Sql.BOOKINGS_COND_SEARCH);
            params.add(like);
            params.add(like);
            sep = " AND ";
        }
        if (status != null && !status.isBlank()) {
            String st = status.trim().toUpperCase();
            if (!List.of("PENDING", "CONFIRMED", "CHECKED_IN", "COMPLETED", "CANCELLED", "NO_SHOW").contains(st)) {
                throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_STATUS_FILTER", "Trạng thái lọc không hợp lệ: " + status);
            }
            sql.append(sep).append(Sql.BOOKINGS_COND_STATUS);
            params.add(st);
            sep = " AND ";
        }
        if (from != null) {
            sql.append(sep).append(Sql.BOOKINGS_COND_FROM);
            params.add(from);
            sep = " AND ";
        }
        if (to != null) {
            sql.append(sep).append(Sql.BOOKINGS_COND_TO);
            params.add(to);
            sep = " AND ";
        }
        sql.append(Sql.BOOKINGS_ORDER).append(Sql.LIMIT);
        params.add(Math.max(1, Math.min(limit, 500)));
        return jdbc.query(sql.toString(), (rs, i) -> mapBooking(rs), params.toArray());
    }

    @Transactional(readOnly = true)
    public BookingDto booking(Long reservationId) {
        List<BookingDto> rows = jdbc.query(Sql.BOOKINGS + Sql.BOOKINGS_BY_ID, (rs, i) -> mapBooking(rs), reservationId);
        if (rows.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "RESERVATION_NOT_FOUND", "Không tìm thấy phiếu đặt " + reservationId);
        }
        return rows.get(0);
    }

    @Transactional(readOnly = true)
    public List<CustomerDto> customers(String q, int limit) {
        StringBuilder sql = new StringBuilder(Sql.CUSTOMERS);
        List<Object> params = new ArrayList<>();
        if (q != null && !q.isBlank()) {
            String like = "%" + q.trim() + "%";
            sql.append(Sql.CUSTOMERS_WHERE);
            params.add(like);
            params.add(like);
            params.add(like);
            params.add(like);
        }
        sql.append(Sql.CUSTOMERS_ORDER).append(Sql.LIMIT);
        params.add(Math.max(1, Math.min(limit, 500)));
        return jdbc.query(sql.toString(), (rs, i) -> {
            long id = rs.getLong("customer_id");
            String ident = rs.getString("identity_number");
            String masked = ident == null || ident.length() < 4 ? "—" : "********" + ident.substring(ident.length() - 4);
            String branch = rs.getString("branch");
            String rooms = rs.getString("rooms_label");
            return new CustomerDto(id, String.format("KH%02d", id), rs.getString("full_name"), masked,
                    branch == null ? "—" : branch, rooms == null ? "—" : rooms);
        }, params.toArray());
    }

    @Transactional(readOnly = true)
    public OverviewDto overview() {
        List<RoomDto> rooms = rooms();
        Map<Long, Long> bookingsPerHotel = new HashMap<>();
        jdbc.query(Sql.BOOKINGS_PER_HOTEL, rs -> {
            bookingsPerHotel.put(rs.getLong(1), rs.getLong(2));
        });
        List<BranchStat> branches = new ArrayList<>();
        for (HotelDto h : hotels()) {
            long total = rooms.stream().filter(r -> r.hotelId().equals(h.hotelId())).count();
            long free = rooms.stream().filter(r -> r.hotelId().equals(h.hotelId()) && "FREE".equals(r.status())).count();
            branches.add(new BranchStat(h.hotelId(), h.hotelName(), total, free, bookingsPerHotel.getOrDefault(h.hotelId(), 0L)));
        }
        long free = rooms.stream().filter(r -> "FREE".equals(r.status())).count();
        Long pending = jdbc.queryForObject(Sql.PENDING_COUNT, Long.class);
        BigDecimal revenue = jdbc.queryForObject(Sql.REVENUE, BigDecimal.class);
        List<BookingDto> all = bookings(null, null, 5);
        return new OverviewDto(rooms.size(), free, pending == null ? 0 : pending, revenue == null ? BigDecimal.ZERO : revenue,
                branches, all.subList(0, Math.min(5, all.size())));
    }

    public BigDecimal payable(Long reservationId) {
        BigDecimal v = jdbc.queryForObject(Sql.PAYABLE, BigDecimal.class, reservationId);
        return v == null ? BigDecimal.ZERO : v;
    }

    public BigDecimal paid(Long reservationId) {
        BigDecimal v = jdbc.queryForObject(Sql.PAID, BigDecimal.class, reservationId);
        return v == null ? BigDecimal.ZERO : v;
    }
}
