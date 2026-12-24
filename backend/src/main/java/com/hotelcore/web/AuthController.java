package com.hotelcore.web;

import com.hotelcore.dto.LoginRequest;
import com.hotelcore.dto.LoginResponse;
import com.hotelcore.exception.ApiException;
import com.hotelcore.security.Session;
import com.hotelcore.security.SessionStore;
import com.hotelcore.service.QueryService;
import jakarta.validation.Valid;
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

    public AuthController(QueryService queryService, SessionStore sessions, BCryptPasswordEncoder encoder) {
        this.queryService = queryService;
        this.sessions = sessions;
        this.encoder = encoder;
    }

    /** portal = "khach" (khách hàng) hoặc "admin" (quản trị, quản lý, lễ tân). */
    @PostMapping("/login")
    public LoginResponse login(@Valid @RequestBody LoginRequest request) {
        QueryService.AccountRow account = queryService.findAccount(request.username().trim());
        if (account == null || !encoder.matches(request.password(), account.passwordHash())) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "BAD_CREDENTIALS", "Sai tên đăng nhập hoặc mật khẩu");
        }
        if (!"ACTIVE".equals(account.status())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "ACCOUNT_LOCKED", "Tài khoản đang bị khóa hoặc ngừng hoạt động");
        }
        boolean staff = !"CUSTOMER".equals(account.role());
        if ("khach".equals(request.portal()) && staff) {
            throw new ApiException(HttpStatus.FORBIDDEN, "WRONG_PORTAL", "Đây là tài khoản nhân viên, hãy đăng nhập ở tab Quản trị viên");
        }
        if ("admin".equals(request.portal()) && !staff) {
            throw new ApiException(HttpStatus.FORBIDDEN, "WRONG_PORTAL", "Đây là tài khoản khách hàng, hãy đăng nhập ở tab Khách hàng");
        }
        Session s = sessions.create(account.accountId(), account.role(), account.customerId(), account.employeeId(), account.fullName());
        return new LoginResponse(s.token(), s.role(), s.fullName(), s.customerId(), s.employeeId());
    }

    @PostMapping("/logout")
    public void logout(@RequestAttribute("session") Session session) {
        sessions.remove(session.token());
    }
}
