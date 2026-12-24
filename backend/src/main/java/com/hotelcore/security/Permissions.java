package com.hotelcore.security;

/**
 * Phân quyền theo vai trò (RBAC), kiểm tra theo đường dẫn và phương thức HTTP.
 * ADMIN: chỉ chức năng hệ thống (/api/admin/system). MANAGER: báo cáo, sửa danh mục, vận hành đặt phòng.
 * RECEPTIONIST: vận hành đặt phòng (xác nhận, nhận/trả phòng, thanh toán, dịch vụ), chỉ xem danh mục. CUSTOMER: đặt phòng của mình.
 */
public final class Permissions {

    private Permissions() {
    }

    /** Trả về thông báo từ chối (HTTP 403) hoặc null nếu được phép. Đường dẫn đã chuẩn hóa về dạng /api/... */
    public static String check(Session s, String method, String path) {
        boolean write = !("GET".equals(method) || "HEAD".equals(method) || "OPTIONS".equals(method));
        if (path.startsWith("/api/auth/")) {
            return null;
        }
        if (path.equals("/api/admin/system") || path.startsWith("/api/admin/system/")) {
            return s.isAdmin() ? null : "Chỉ tài khoản Quản trị mới dùng được chức năng hệ thống";
        }
        if (s.isAdmin()) {
            return "Tài khoản Quản trị chỉ dùng cổng Quản trị (admin.html)";
        }
        if (path.startsWith("/api/admin/")) {
            if (!s.isStaff()) {
                return "Chỉ nhân viên mới được dùng chức năng quản trị";
            }
            if (path.startsWith("/api/admin/reports/") && !s.isManager()) {
                return "Chỉ Quản lý mới được xem báo cáo";
            }
            if (write && isMasterData(path) && !s.isManager()) {
                return "Lễ tân chỉ được xem, chỉ Quản lý mới được sửa";
            }
        }
        return null;
    }

    private static boolean isMasterData(String path) {
        return path.matches("^/api/admin/(hotels|room-types|rooms|rate-plans|services)(/.*)?$");
    }
}
