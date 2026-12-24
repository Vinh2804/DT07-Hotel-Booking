package com.hotelcore.security;

import java.time.Instant;

/** Phiên đăng nhập trong bộ nhớ (đủ cho bản demo; bản thật nên dùng JWT hoặc Spring Security). */
public record Session(String token, Long accountId, String role, Long customerId, Long employeeId,
                      String fullName, Instant expiresAt) {

    public boolean isStaff() {
        return !"CUSTOMER".equals(role);
    }

    public boolean isCustomer() {
        return "CUSTOMER".equals(role);
    }

    public boolean isAdmin() {
        return "ADMIN".equals(role);
    }

    public boolean isManager() {
        return "MANAGER".equals(role);
    }

    public boolean isReceptionist() {
        return "RECEPTIONIST".equals(role);
    }
}
