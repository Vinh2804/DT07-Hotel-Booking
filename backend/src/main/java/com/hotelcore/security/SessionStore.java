package com.hotelcore.security;

import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class SessionStore {

    private final Map<String, Session> sessions = new ConcurrentHashMap<>();
    private final Duration ttl;

    public SessionStore(@Value("${app.session.ttl-minutes:480}") long ttlMinutes) {
        this.ttl = Duration.ofMinutes(ttlMinutes);
    }

    public Session create(Long accountId, String role, Long customerId, Long employeeId, String fullName) {
        String token = UUID.randomUUID().toString();
        Session s = new Session(token, accountId, role, customerId, employeeId, fullName, Instant.now().plus(ttl));
        sessions.put(token, s);
        return s;
    }

    public Session find(String token) {
        if (token == null) {
            return null;
        }
        Session s = sessions.get(token);
        if (s != null && s.expiresAt().isBefore(Instant.now())) {
            sessions.remove(token);
            return null;
        }
        return s;
    }

    /** Xóa mọi phiên của một tài khoản (khi khóa tài khoản, đặt lại mật khẩu hoặc đổi quyền). */
    public void removeByAccount(Long accountId) {
        sessions.values().removeIf(s -> s.accountId() != null && s.accountId().equals(accountId));
    }

    public void remove(String token) {
        if (token != null) {
            sessions.remove(token);
        }
    }
}
