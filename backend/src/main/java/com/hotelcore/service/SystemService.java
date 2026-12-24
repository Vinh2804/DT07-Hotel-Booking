package com.hotelcore.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.hotelcore.exception.ApiException;
import com.hotelcore.security.Session;
import com.hotelcore.security.SessionStore;
import java.security.SecureRandom;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Chức năng hệ thống dành cho Quản trị: nhật ký hoạt động, quản lý tài khoản, phân quyền người dùng. */
@Service
public class SystemService {

    private static final List<String> STAFF_ROLES = List.of("ADMIN", "MANAGER", "RECEPTIONIST");
    private static final String PASSWORD_CHARS = "abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789";

    private final JdbcTemplate jdbc;
    private final SessionStore sessions;
    private final BCryptPasswordEncoder encoder;
    private final ObjectMapper mapper;

    public SystemService(JdbcTemplate jdbc, SessionStore sessions, BCryptPasswordEncoder encoder, ObjectMapper mapper) {
        this.jdbc = jdbc;
        this.sessions = sessions;
        this.encoder = encoder;
        this.mapper = mapper;
    }

    // ------------------------------------------------------------------ NHẬT KÝ
    /** Ghi nhật ký (bảng activity_logs chỉ cho thêm, không sửa hoặc xóa). Không bao giờ ghi mật khẩu vào detail. */
    public void log(Long accountId, String action, String entityType, Long entityId, Map<String, Object> detail, String ip) {
        String json = "{}";
        try {
            if (detail != null) {
                json = mapper.writeValueAsString(detail);
            }
        } catch (Exception e) {
            json = "{}";
        }
        String safeIp = ip == null ? null : ip.replaceAll("%.*$", "");
        if (safeIp != null && !safeIp.matches("^[0-9a-fA-F:.]{2,45}$")) {
            safeIp = null;
        }
        // account_id lấy qua truy vấn con để không lỗi khóa ngoại nếu tài khoản không còn (ví dụ sau khi khôi phục dữ liệu cũ)
        jdbc.update("""
                INSERT INTO activity_logs (account_id, action, entity_type, entity_id, detail, ip_address)
                VALUES ((SELECT account_id FROM accounts WHERE account_id = ?), ?, ?, ?, ?::jsonb, ?::inet)
                """, accountId, action, entityType, entityId, json, safeIp);
    }

    public void log(Session session, String action, String entityType, Long entityId, Map<String, Object> detail) {
        log(session == null ? null : session.accountId(), action, entityType, entityId, detail, null);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> logs(String q, String action, LocalDate from, LocalDate to, int limit) {
        StringBuilder sql = new StringBuilder("""
                SELECT l.log_id, to_char(l.created_at, 'YYYY-MM-DD HH24:MI:SS') AS created_at, a.username, r.role_name,
                       l.action, l.entity_type, l.entity_id, l.detail::text AS detail, host(l.ip_address) AS ip
                  FROM activity_logs l
                  LEFT JOIN accounts a ON a.account_id = l.account_id
                  LEFT JOIN roles r ON r.role_id = a.role_id
                """);
        List<String> cond = new ArrayList<>();
        List<Object> args = new ArrayList<>();
        if (q != null && !q.isBlank()) {
            cond.add("(a.username ILIKE ? OR l.action ILIKE ? OR l.detail::text ILIKE ?)");
            String like = "%" + q.trim() + "%";
            args.add(like);
            args.add(like);
            args.add(like);
        }
        if (action != null && !action.isBlank()) {
            cond.add("l.action = ?");
            args.add(action.trim());
        }
        if (from != null) {
            cond.add("l.created_at >= ?");
            args.add(from.atStartOfDay());
        }
        if (to != null) {
            cond.add("l.created_at < ?");
            args.add(to.plusDays(1).atStartOfDay());
        }
        if (!cond.isEmpty()) {
            sql.append(" WHERE ").append(String.join(" AND ", cond));
        }
        sql.append(" ORDER BY l.log_id DESC LIMIT ?");
        args.add(Math.max(1, Math.min(limit, 500)));
        return jdbc.queryForList(sql.toString(), args.toArray());
    }

    @Transactional(readOnly = true)
    public List<String> logActions() {
        return jdbc.queryForList("SELECT DISTINCT action FROM activity_logs ORDER BY action", String.class);
    }

    // ------------------------------------------------------------------ TÀI KHOẢN
    @Transactional(readOnly = true)
    public List<Map<String, Object>> accounts(String q, String role, String status, int limit) {
        StringBuilder sql = new StringBuilder("""
                SELECT a.account_id, a.username, r.role_name, a.account_status,
                       COALESCE(c.full_name, e.full_name) AS full_name, h.hotel_name,
                       (a.employee_id IS NOT NULL) AS is_staff, to_char(a.created_at, 'YYYY-MM-DD HH24:MI') AS created_at
                  FROM accounts a
                  JOIN roles r ON r.role_id = a.role_id
                  LEFT JOIN customers c ON c.customer_id = a.customer_id
                  LEFT JOIN employees e ON e.employee_id = a.employee_id
                  LEFT JOIN hotels h ON h.hotel_id = e.hotel_id
                """);
        List<String> cond = new ArrayList<>();
        List<Object> args = new ArrayList<>();
        if (q != null && !q.isBlank()) {
            cond.add("(a.username ILIKE ? OR COALESCE(c.full_name, e.full_name) ILIKE ?)");
            String like = "%" + q.trim() + "%";
            args.add(like);
            args.add(like);
        }
        if (role != null && !role.isBlank()) {
            cond.add("r.role_name = ?");
            args.add(role.trim());
        }
        if (status != null && !status.isBlank()) {
            cond.add("a.account_status = ?");
            args.add(status.trim());
        }
        if (!cond.isEmpty()) {
            sql.append(" WHERE ").append(String.join(" AND ", cond));
        }
        sql.append(" ORDER BY (a.employee_id IS NULL), a.account_id LIMIT ?");
        args.add(Math.max(1, Math.min(limit, 500)));
        return jdbc.queryForList(sql.toString(), args.toArray());
    }

    private Map<String, Object> account(Long id) {
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT a.account_id, a.username, r.role_name, a.account_status, a.employee_id
                  FROM accounts a JOIN roles r ON r.role_id = a.role_id WHERE a.account_id = ?
                """, id);
        if (rows.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "ACCOUNT_NOT_FOUND", "Không tìm thấy tài khoản " + id);
        }
        return rows.get(0);
    }

    private int activeAdmins(Long exceptAccountId) {
        Integer n = jdbc.queryForObject("""
                SELECT COUNT(*) FROM accounts a JOIN roles r ON r.role_id = a.role_id
                 WHERE r.role_name = 'ADMIN' AND a.account_status = 'ACTIVE' AND a.account_id <> ?
                """, Integer.class, exceptAccountId);
        return n == null ? 0 : n;
    }

    @Transactional
    public Map<String, Object> setStatus(Session session, Long id, String status) {
        if (!"ACTIVE".equals(status) && !"LOCKED".equals(status)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_STATUS", "Trạng thái chỉ là ACTIVE (mở) hoặc LOCKED (khóa)");
        }
        Map<String, Object> acc = account(id);
        if ("LOCKED".equals(status)) {
            if (id.equals(session.accountId())) {
                throw new ApiException(HttpStatus.CONFLICT, "CANNOT_LOCK_SELF", "Không thể tự khóa tài khoản đang đăng nhập");
            }
            if ("ADMIN".equals(acc.get("role_name")) && activeAdmins(id) == 0) {
                throw new ApiException(HttpStatus.CONFLICT, "LAST_ADMIN", "Không thể khóa tài khoản Quản trị cuối cùng");
            }
        }
        jdbc.update("UPDATE accounts SET account_status = ? WHERE account_id = ?", status, id);
        if ("LOCKED".equals(status)) {
            sessions.removeByAccount(id);
        }
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("username", acc.get("username"));
        d.put("from", acc.get("account_status"));
        d.put("to", status);
        log(session, "LOCKED".equals(status) ? "ACCOUNT_LOCK" : "ACCOUNT_UNLOCK", "ACCOUNT", id, d);
        return account(id);
    }

    /** Đặt lại mật khẩu; nếu không gửi mật khẩu mới thì sinh ngẫu nhiên và trả về đúng một lần. */
    @Transactional
    public Map<String, Object> resetPassword(Session session, Long id, String newPassword) {
        Map<String, Object> acc = account(id);
        String password = newPassword == null ? "" : newPassword.trim();
        boolean generated = password.isEmpty();
        if (generated) {
            SecureRandom rnd = new SecureRandom();
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < 10; i++) {
                sb.append(PASSWORD_CHARS.charAt(rnd.nextInt(PASSWORD_CHARS.length())));
            }
            password = sb.toString();
        } else if (password.length() < 8) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "WEAK_PASSWORD", "Mật khẩu mới phải có ít nhất 8 ký tự");
        }
        jdbc.update("UPDATE accounts SET password_hash = ? WHERE account_id = ?", encoder.encode(password), id);
        sessions.removeByAccount(id);
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("username", acc.get("username"));
        d.put("generated", generated);
        log(session, "ACCOUNT_RESET_PASSWORD", "ACCOUNT", id, d);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("accountId", id);
        out.put("username", acc.get("username"));
        out.put("newPassword", password);
        out.put("generated", generated);
        return out;
    }

    // ------------------------------------------------------------------ PHÂN QUYỀN
    /** Danh sách vai trò, số tài khoản và các chức năng được phép của mỗi vai trò. */
    @Transactional(readOnly = true)
    public List<Map<String, Object>> roles() {
        Map<String, Integer> counts = new LinkedHashMap<>();
        for (Map<String, Object> row : jdbc.queryForList("""
                SELECT r.role_name, COUNT(a.account_id) AS n FROM roles r LEFT JOIN accounts a ON a.role_id = r.role_id GROUP BY r.role_name
                """)) {
            counts.put(String.valueOf(row.get("role_name")), ((Number) row.get("n")).intValue());
        }
        List<Map<String, Object>> out = new ArrayList<>();
        out.add(role("ADMIN", "Quản trị", counts, List.of("Sao lưu dữ liệu", "Xem nhật ký hoạt động", "Khôi phục dữ liệu",
                "Phân quyền người dùng", "Quản lý tài khoản")));
        out.add(role("MANAGER", "Quản lý", counts, List.of("Xem báo cáo doanh thu", "Xem báo cáo công suất phòng",
                "Thiết lập giá phòng", "Quản lý phòng", "Quản lý loại phòng", "Quản lý khách sạn",
                "Xem và xử lý đặt phòng")));
        out.add(role("RECEPTIONIST", "Lễ tân", counts, List.of("Xác nhận thanh toán", "Tính phí dịch vụ phát sinh", "Thêm dịch vụ",
                "Làm thủ tục nhận phòng", "Làm thủ tục trả phòng", "Chỉ xem (không sửa): phòng, loại phòng, khách sạn, giá phòng")));
        out.add(role("CUSTOMER", "Khách hàng", counts, List.of("Tìm kiếm phòng trống", "Đặt phòng", "Thanh toán",
                "Thay đổi ngày đặt phòng", "Hủy đặt phòng", "Xem lịch sử đặt phòng")));
        return out;
    }

    private Map<String, Object> role(String code, String label, Map<String, Integer> counts, List<String> permissions) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("role", code);
        m.put("label", label);
        m.put("accounts", counts.getOrDefault(code, 0));
        m.put("permissions", permissions);
        return m;
    }

    @Transactional
    public Map<String, Object> setRole(Session session, Long id, String role) {
        if (role == null || !STAFF_ROLES.contains(role)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_ROLE", "Vai trò chỉ là ADMIN, MANAGER hoặc RECEPTIONIST");
        }
        Map<String, Object> acc = account(id);
        if (acc.get("employee_id") == null) {
            throw new ApiException(HttpStatus.CONFLICT, "NOT_STAFF", "Chỉ đổi quyền cho tài khoản nhân viên; tài khoản khách hàng luôn là CUSTOMER");
        }
        if (id.equals(session.accountId())) {
            throw new ApiException(HttpStatus.CONFLICT, "CANNOT_CHANGE_SELF", "Không thể tự đổi quyền của tài khoản đang đăng nhập");
        }
        String old = String.valueOf(acc.get("role_name"));
        if ("ADMIN".equals(old) && !"ADMIN".equals(role) && activeAdmins(id) == 0) {
            throw new ApiException(HttpStatus.CONFLICT, "LAST_ADMIN", "Không thể hạ quyền Quản trị cuối cùng");
        }
        jdbc.update("UPDATE accounts SET role_id = (SELECT role_id FROM roles WHERE role_name = ?) WHERE account_id = ?", role, id);
        sessions.removeByAccount(id);
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("username", acc.get("username"));
        d.put("from", old);
        d.put("to", role);
        log(session, "ROLE_CHANGE", "ACCOUNT", id, d);
        return account(id);
    }
}
