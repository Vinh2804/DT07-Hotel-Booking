package com.hotelcore.web;

import com.hotelcore.security.Session;
import com.hotelcore.service.BackupService;
import com.hotelcore.service.SystemService;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Cổng Quản trị: nhật ký, tài khoản, phân quyền, sao lưu, khôi phục. Chỉ vai trò ADMIN (xem Permissions). */
@RestController
@RequestMapping({"/api/admin/system", "/api/v1/admin/system"})
public class SystemController {

    private final SystemService system;
    private final BackupService backups;

    public SystemController(SystemService system, BackupService backups) {
        this.system = system;
        this.backups = backups;
    }

    // ---- Quản lý tài khoản
    @GetMapping("/accounts")
    public List<Map<String, Object>> accounts(@RequestParam(required = false) String q,
                                              @RequestParam(required = false) String role,
                                              @RequestParam(required = false) String status,
                                              @RequestParam(defaultValue = "100") int limit) {
        return system.accounts(q, role, status, limit);
    }

    @PostMapping("/accounts/{id}/status")
    public Map<String, Object> setStatus(@RequestAttribute("session") Session session, @PathVariable Long id,
                                         @RequestBody Map<String, String> body) {
        return system.setStatus(session, id, body.get("status"));
    }

    @PostMapping("/accounts/{id}/reset-password")
    public Map<String, Object> resetPassword(@RequestAttribute("session") Session session, @PathVariable Long id,
                                             @RequestBody Map<String, String> body) {
        return system.resetPassword(session, id, body.get("newPassword"));
    }

    // ---- Phân quyền người dùng
    @GetMapping("/roles")
    public List<Map<String, Object>> roles() {
        return system.roles();
    }

    @PostMapping("/accounts/{id}/role")
    public Map<String, Object> setRole(@RequestAttribute("session") Session session, @PathVariable Long id,
                                       @RequestBody Map<String, String> body) {
        return system.setRole(session, id, body.get("role"));
    }

    // ---- Nhật ký hoạt động
    @GetMapping("/logs")
    public List<Map<String, Object>> logs(@RequestParam(required = false) String q,
                                          @RequestParam(required = false) String action,
                                          @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
                                          @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
                                          @RequestParam(defaultValue = "200") int limit) {
        return system.logs(q, action, from, to, limit);
    }

    @GetMapping("/logs/actions")
    public List<String> logActions() {
        return system.logActions();
    }

    // ---- Sao lưu và khôi phục
    @GetMapping("/backups/status")
    public Map<String, Object> backupStatus() {
        return backups.status();
    }

    @GetMapping("/backups")
    public List<Map<String, Object>> backupList() {
        return backups.list();
    }

    @PostMapping("/backups")
    public Map<String, Object> backupCreate(@RequestAttribute("session") Session session, @RequestBody Map<String, String> body) {
        return backups.create(session, body.get("note"));
    }

    @GetMapping("/backups/{id}/download")
    public ResponseEntity<byte[]> backupDownload(@PathVariable Long id) {
        Object[] f = backups.download(id);
        return ResponseEntity.ok()
                .header("Content-Disposition", "attachment; filename=\"" + f[0] + "\"")
                .header("Content-Type", "application/octet-stream")
                .body((byte[]) f[1]);
    }

    @PostMapping("/backups/{id}/restore")
    public Map<String, Object> backupRestore(@RequestAttribute("session") Session session, @PathVariable Long id,
                                             @RequestBody Map<String, String> body) {
        return backups.restore(session, id, body.get("confirm"));
    }
}
