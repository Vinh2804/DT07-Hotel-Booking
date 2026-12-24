package com.hotelcore.config;

import com.hotelcore.security.Permissions;
import com.hotelcore.security.Session;
import com.hotelcore.security.SessionStore;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

/** Kiểm tra Bearer token cho mọi đường dẫn /api (trừ đăng nhập) và phân quyền theo vai trò (xem Permissions). */
@Component
public class AuthInterceptor implements HandlerInterceptor {

    private final SessionStore sessions;

    public AuthInterceptor(SessionStore sessions) {
        this.sessions = sessions;
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) throws Exception {
        if ("OPTIONS".equals(request.getMethod())) {
            return true;
        }
        String path = request.getRequestURI();
        if (!path.startsWith("/api/") || path.equals("/api/auth/login") || path.equals("/api/v1/auth/login")) {
            return true;
        }
        String header = request.getHeader("Authorization");
        Session session = (header != null && header.startsWith("Bearer ")) ? sessions.find(header.substring(7)) : null;
        if (session == null) {
            reject(response, 401, "UNAUTHORIZED", "Chưa đăng nhập hoặc phiên đã hết hạn");
            return false;
        }
        String normalized = path.startsWith("/api/v1/") ? "/api/" + path.substring("/api/v1/".length()) : path;
        String denied = Permissions.check(session, request.getMethod(), normalized);
        if (denied != null) {
            reject(response, 403, "FORBIDDEN", denied);
            return false;
        }
        request.setAttribute("session", session);
        return true;
    }

    private void reject(HttpServletResponse response, int status, String code, String message) throws Exception {
        response.setStatus(status);
        response.setContentType("application/json;charset=UTF-8");
        response.getWriter().write("{\"code\":\"" + code + "\",\"message\":\"" + message + "\"}");
    }
}
