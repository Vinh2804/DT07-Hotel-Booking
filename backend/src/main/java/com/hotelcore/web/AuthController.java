package com.hotelcore.web;

import com.hotelcore.dto.LoginRequest;
import com.hotelcore.dto.LoginResponse;
import com.hotelcore.exception.ApiException;
import com.hotelcore.security.Session;
import com.hotelcore.security.SessionStore;
import com.hotelcore.service.QueryService;
import com.hotelcore.service.SystemService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping({"/api/auth", "/api/v1/auth"})
public class AuthController {

    private final QueryService queryService;
    private final SessionStore sessions;
    private final BCryptPasswordEncoder encoder;
    private final SystemService system;

    public AuthController(QueryService queryService, SessionStore sessions, BCryptPasswordEncoder encoder, SystemService system) {
        this.queryService = queryService;
        this.sessions = sessions;
        this.encoder = encoder;
        this.system = system;
    }

    /**
     * Đăng nhập một cửa: gửi tên đăng nhập và mật khẩu, máy chủ trả về vai trò thật của tài khoản (role) để giao diện
     * chuyển đúng màn hình (khách hàng, Quản lý/Lễ tân, Quản trị). Tên đăng nhập có thể viết đầy đủ hoặc dạng
     * "nv2@nhanvien", "nv1@quantri" (xem QueryService.findAccount). Vai trò luôn lấy từ cơ sở dữ liệu.
     * Tham số portal là tùy chọn, giữ lại để tương thích: nếu có ("khach", "admin", "system") thì chỉ nhận đúng nhóm tài khoản đó.
     * Đăng nhập đúng và sai đều được ghi vào nhật ký hoạt động.
     */
    @PostMapping("/login")
    public LoginResponse login(@Valid @RequestBody LoginRequest request, HttpServletRequest http) {
        String ip = http.getRemoteAddr();
        String typed = request.username().trim();
        QueryService.AccountRow account = queryService.findAccount(typed);
        if (account == null || !encoder.matches(request.password(), account.passwordHash())) {
            if (account != null) {
                system.log(account.accountId(), "LOGIN_FAILED", "ACCOUNT", account.accountId(), Map.of("reason", "wrong_password"), ip);
            }
            throw new ApiException(HttpStatus.UNAUTHORIZED, "BAD_CREDENTIALS", "Sai tên đăng nhập hoặc mật khẩu");
        }
        if (!"ACTIVE".equals(account.status())) {
            system.log(account.accountId(), "LOGIN_FAILED", "ACCOUNT", account.accountId(), Map.of("reason", "locked"), ip);
            throw new ApiException(HttpStatus.FORBIDDEN, "ACCOUNT_LOCKED", "Tài khoản đang bị khóa hoặc ngừng hoạt động");
        }
        String role = account.role();
        String portal = request.portal() == null ? "" : request.portal();
        if ("system".equals(portal)) {
            if (!"ADMIN".equals(role)) {
                deny(account, ip, "wrong_portal");
                throw new ApiException(HttpStatus.FORBIDDEN, "WRONG_PORTAL", "Cổng Quản trị chỉ dành cho tài khoản Quản trị");
            }
        } else if ("khach".equals(portal)) {
            if (!"CUSTOMER".equals(role)) {
                deny(account, ip, "wrong_portal");
                throw new ApiException(HttpStatus.FORBIDDEN, "WRONG_PORTAL",
                        "Đây là tài khoản nhân viên, hãy đăng nhập ở tab Nhân viên (hoặc cổng Quản trị nếu là Quản trị)");
            }
        } else if ("admin".equals(portal)) {
            if ("CUSTOMER".equals(role)) {
                deny(account, ip, "wrong_portal");
                throw new ApiException(HttpStatus.FORBIDDEN, "WRONG_PORTAL", "Đây là tài khoản khách hàng, hãy đăng nhập ở tab Khách hàng");
            }
            if ("ADMIN".equals(role)) {
                deny(account, ip, "wrong_portal");
                throw new ApiException(HttpStatus.FORBIDDEN, "WRONG_PORTAL",
                        "Tài khoản Quản trị đăng nhập ở cổng Quản trị riêng (admin.html), không dùng màn hình này");
            }
        }
        Session s = sessions.create(account.accountId(), role, account.customerId(), account.employeeId(), account.fullName());
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("role", role);
        d.put("username", typed);
        if (!portal.isEmpty()) {
            d.put("portal", portal);
        }
        system.log(account.accountId(), "LOGIN", "ACCOUNT", account.accountId(), d, ip);
        return new LoginResponse(s.token(), s.role(), s.fullName(), s.customerId(), s.employeeId(), s.accountId());
    }

    private void deny(QueryService.AccountRow account, String ip, String reason) {
        system.log(account.accountId(), "LOGIN_FAILED", "ACCOUNT", account.accountId(), Map.of("reason", reason), ip);
    }

    @PostMapping("/logout")
    public void logout(@RequestAttribute("session") Session session) {
        system.log(session, "LOGOUT", "ACCOUNT", session.accountId(), Map.of());
        sessions.remove(session.token());
    }
}
