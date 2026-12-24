package com.hotelcore.service;

import com.hotelcore.exception.ApiException;
import com.hotelcore.security.Session;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.TimeUnit;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.sql.DataSource;
import com.zaxxer.hikari.HikariDataSource;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/**
 * Sao lưu và khôi phục dữ liệu bằng pg_dump / pg_restore của PostgreSQL.
 * Mật khẩu CSDL chỉ truyền qua biến môi trường PGPASSWORD của tiến trình con, không ghi vào tệp hay nhật ký.
 * Khôi phục = tự sao lưu trước, xóa schema public rồi nạp lại từ tệp; nạp lỗi thì tự quay về bản vừa sao lưu.
 */
@Service
public class BackupService {

    private static final Pattern URL = Pattern.compile("^jdbc:postgresql://([^:/?]+)(?::(\\d+))?/([^?]+)");
    private static final String CONFIRM_TEXT = "KHOI PHUC";

    private final JdbcTemplate jdbc;
    private final SystemService system;
    private final DataSource dataSource;
    private final Path dir;
    private final String pgBin;
    private final String host;
    private final String port;
    private final String db;
    private final String user;
    private final String password;

    public BackupService(JdbcTemplate jdbc, SystemService system, DataSource dataSource,
                         @Value("${spring.datasource.url}") String url,
                         @Value("${spring.datasource.username}") String user,
                         @Value("${spring.datasource.password:}") String password,
                         @Value("${app.backup.dir:backups}") String dir,
                         @Value("${app.backup.pg-bin:}") String pgBin) {
        this.jdbc = jdbc;
        this.system = system;
        this.dataSource = dataSource;
        Matcher m = URL.matcher(url == null ? "" : url);
        if (m.find()) {
            this.host = m.group(1);
            this.port = m.group(2) == null ? "5432" : m.group(2);
            this.db = m.group(3);
        } else {
            this.host = "localhost";
            this.port = "5432";
            this.db = "hotelcore";
        }
        this.user = user;
        this.password = password == null ? "" : password;
        this.dir = Path.of(dir).toAbsolutePath().normalize();
        this.pgBin = pgBin == null ? "" : pgBin.trim();
    }

    private record Result(int exit, String output) {
    }

    // ------------------------------------------------------------------ công cụ dòng lệnh
    private static boolean windows() {
        return System.getProperty("os.name", "").toLowerCase().contains("win");
    }

    private String tool(String name) {
        String exe = windows() ? name + ".exe" : name;
        if (!pgBin.isEmpty()) {
            return Path.of(pgBin, exe).toString();
        }
        if (windows()) {
            Path root = Path.of(System.getenv().getOrDefault("ProgramFiles", "C:\\Program Files"), "PostgreSQL");
            if (Files.isDirectory(root)) {
                try (var s = Files.list(root)) {
                    var best = s.filter(p -> Files.exists(p.resolve("bin").resolve(exe)))
                            .max(Comparator.comparingInt(p -> versionOf(p.getFileName().toString())));
                    if (best.isPresent()) {
                        return best.get().resolve("bin").resolve(exe).toString();
                    }
                } catch (IOException e) {
                    // bỏ qua, dùng PATH
                }
            }
        }
        return exe;
    }

    private static int versionOf(String folderName) {
        try {
            return Integer.parseInt(folderName.replaceAll("[^0-9].*$", ""));
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    private Result run(List<String> cmd, int timeoutSeconds) {
        Path out = null;
        try {
            out = Files.createTempFile("hotelcore-pg-", ".log");
            ProcessBuilder pb = new ProcessBuilder(cmd);
            pb.redirectErrorStream(true);
            pb.redirectOutput(out.toFile());
            if (!password.isEmpty()) {
                pb.environment().put("PGPASSWORD", password);
            }
            Process p = pb.start();
            if (!p.waitFor(timeoutSeconds, TimeUnit.SECONDS)) {
                p.destroyForcibly();
                return new Result(-1, "Quá thời gian chờ (" + timeoutSeconds + " giây)");
            }
            return new Result(p.exitValue(), Files.readString(out, StandardCharsets.UTF_8));
        } catch (IOException e) {
            return new Result(-1, "Không chạy được " + cmd.get(0) + ": " + e.getMessage()
                    + ". Hãy đặt biến môi trường PG_BIN trỏ tới thư mục bin của PostgreSQL.");
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            return new Result(-1, "Bị ngắt giữa chừng");
        } finally {
            if (out != null) {
                try {
                    Files.deleteIfExists(out);
                } catch (IOException e) {
                    // bỏ qua
                }
            }
        }
    }

    private static String shorten(String s) {
        String t = s == null ? "" : s.trim();
        return t.length() > 600 ? t.substring(t.length() - 600) : t;
    }

    private List<String> conn(String tool) {
        List<String> c = new ArrayList<>();
        c.add(tool);
        c.add("-h");
        c.add(host);
        c.add("-p");
        c.add(port);
        c.add("-U");
        c.add(user);
        return c;
    }

    // ------------------------------------------------------------------ trạng thái và danh sách
    public Map<String, Object> status() {
        Result r = run(List.of(tool("pg_dump"), "--version"), 15);
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("pgDumpAvailable", r.exit() == 0);
        m.put("pgDumpVersion", r.exit() == 0 ? r.output().trim() : null);
        m.put("pgDumpMessage", r.exit() == 0 ? null : shorten(r.output()));
        m.put("database", db);
        m.put("backupDir", dir.toString());
        m.put("restoreConfirmText", CONFIRM_TEXT);
        return m;
    }

    public List<Map<String, Object>> list() {
        List<Map<String, Object>> rows = jdbc.queryForList("""
                SELECT b.backup_id, b.backup_code, b.backup_type, b.file_path AS file_name, b.file_size, b.backup_status,
                       to_char(b.started_at, 'YYYY-MM-DD HH24:MI:SS') AS started_at,
                       to_char(b.finished_at, 'YYYY-MM-DD HH24:MI:SS') AS finished_at,
                       to_char(b.restored_at, 'YYYY-MM-DD HH24:MI:SS') AS restored_at,
                       b.note, a.username AS created_by
                  FROM backup_records b LEFT JOIN accounts a ON a.account_id = b.created_by
                 ORDER BY b.backup_id DESC LIMIT 100
                """);
        for (Map<String, Object> r : rows) {
            Object f = r.get("file_name");
            r.put("file_exists", f != null && Files.exists(dir.resolve(String.valueOf(f))));
        }
        return rows;
    }

    private Map<String, Object> record(Long id) {
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT backup_id, backup_code, file_path, file_size, checksum, backup_status FROM backup_records WHERE backup_id = ?", id);
        if (rows.isEmpty()) {
            throw new ApiException(HttpStatus.NOT_FOUND, "BACKUP_NOT_FOUND", "Không tìm thấy bản sao lưu " + id);
        }
        return rows.get(0);
    }

    private static String sha256(Path file) throws IOException {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            try (var in = Files.newInputStream(file)) {
                byte[] buf = new byte[65536];
                int n;
                while ((n = in.read(buf)) > 0) {
                    md.update(buf, 0, n);
                }
            }
            return java.util.HexFormat.of().formatHex(md.digest());
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new IOException(e);
        }
    }

    // ------------------------------------------------------------------ SAO LƯU
    public Map<String, Object> create(Session session, String note) {
        return createBackup(session, note == null || note.isBlank() ? null : note.trim());
    }

    /** Mã sao lưu theo thời gian; nếu trùng (hai bản trong cùng một giây) thì thêm hậu tố -2, -3... để không ghi đè tệp. */
    private String nextCode() {
        String base = "BK" + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"));
        String code = base;
        int n = 1;
        while (Files.exists(dir.resolve(code + ".dump"))
                || Integer.valueOf(0).compareTo(jdbc.queryForObject("SELECT COUNT(*) FROM backup_records WHERE backup_code = ?", Integer.class, code)) < 0) {
            n++;
            code = base + "-" + n;
        }
        return code;
    }

    // synchronized: chỉ một thao tác sao lưu/khôi phục chạy tại một thời điểm
    private synchronized Map<String, Object> createBackup(Session session, String note) {
        String code = nextCode();
        String fileName = code + ".dump";
        Path file = dir.resolve(fileName);
        try {
            Files.createDirectories(dir);
        } catch (IOException e) {
            throw new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, "BACKUP_FAILED", "Không tạo được thư mục sao lưu: " + dir);
        }
        List<String> cmd = conn(tool("pg_dump"));
        cmd.addAll(List.of("-d", db, "-Fc", "--no-owner", "-f", file.toString()));
        Result r = run(cmd, 300);
        if (r.exit() != 0 || !Files.exists(file)) {
            try {
                Files.deleteIfExists(file);
            } catch (IOException e) {
                // bỏ qua
            }
            jdbc.update("""
                    INSERT INTO backup_records (backup_code, backup_type, file_path, backup_status, created_by, finished_at, note)
                    VALUES (?, 'FULL', ?, 'FAILED', ?, CURRENT_TIMESTAMP, ?)
                    """, code, fileName, session.accountId(), shorten(r.output()));
            Map<String, Object> d = new LinkedHashMap<>();
            d.put("code", code);
            system.log(session, "BACKUP_FAILED", "BACKUP", null, d);
            throw new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, "BACKUP_FAILED", "Sao lưu thất bại: " + shorten(r.output()));
        }
        try {
            long size = Files.size(file);
            String sum = sha256(file);
            // ghi bản ghi SAU khi dump xong để bản sao lưu không chứa chính dòng "đang chạy" của nó
            jdbc.update("""
                    INSERT INTO backup_records (backup_code, backup_type, file_path, file_size, checksum, backup_status, created_by, finished_at, note)
                    VALUES (?, 'FULL', ?, ?, ?, 'SUCCESS', ?, CURRENT_TIMESTAMP, ?)
                    """, code, fileName, size, sum, session.accountId(), note);
            Map<String, Object> d = new LinkedHashMap<>();
            d.put("code", code);
            d.put("bytes", size);
            system.log(session, "BACKUP_CREATE", "BACKUP", null, d);
            Map<String, Object> out = new LinkedHashMap<>();
            out.put("code", code);
            out.put("fileName", fileName);
            out.put("size", size);
            return out;
        } catch (IOException e) {
            throw new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, "BACKUP_FAILED", "Không đọc được tệp sao lưu: " + e.getMessage());
        }
    }

    /** Đọc tệp để tải về; trả về [tên tệp, nội dung]. */
    public Object[] download(Long id) {
        Map<String, Object> rec = record(id);
        Path file = dir.resolve(String.valueOf(rec.get("file_path"))).normalize();
        if (!file.startsWith(dir) || !Files.exists(file)) {
            throw new ApiException(HttpStatus.NOT_FOUND, "FILE_MISSING", "Tệp sao lưu không còn trên máy chủ");
        }
        try {
            return new Object[]{file.getFileName().toString(), Files.readAllBytes(file)};
        } catch (IOException e) {
            throw new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, "READ_FAILED", "Không đọc được tệp: " + e.getMessage());
        }
    }

    // ------------------------------------------------------------------ KHÔI PHỤC
    public synchronized Map<String, Object> restore(Session session, Long id, String confirm) {
        if (confirm == null || !CONFIRM_TEXT.equalsIgnoreCase(confirm.trim())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "CONFIRM_REQUIRED", "Gõ đúng chữ " + CONFIRM_TEXT + " để xác nhận khôi phục");
        }
        Map<String, Object> rec = record(id);
        if (!"SUCCESS".equals(rec.get("backup_status"))) {
            throw new ApiException(HttpStatus.CONFLICT, "BACKUP_NOT_USABLE", "Chỉ khôi phục từ bản sao lưu thành công");
        }
        String fileName = String.valueOf(rec.get("file_path"));
        Path file = dir.resolve(fileName).normalize();
        if (!file.startsWith(dir) || !Files.exists(file)) {
            throw new ApiException(HttpStatus.NOT_FOUND, "FILE_MISSING", "Tệp sao lưu không còn trên máy chủ");
        }
        try {
            Object sum = rec.get("checksum");
            if (sum != null && !sum.toString().equalsIgnoreCase(sha256(file))) {
                throw new ApiException(HttpStatus.CONFLICT, "CHECKSUM_MISMATCH", "Tệp sao lưu đã bị thay đổi, không thể khôi phục");
            }
        } catch (IOException e) {
            throw new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, "READ_FAILED", "Không đọc được tệp: " + e.getMessage());
        }
        String code = String.valueOf(rec.get("backup_code"));
        Long accountId = session.accountId();

        // 1) sao lưu an toàn trước khi ghi đè
        Map<String, Object> pre = createBackup(session, "Tự động sao lưu trước khi khôi phục " + code);
        Path preFile = dir.resolve(String.valueOf(pre.get("fileName")));

        // 2) chụp danh sách bản sao lưu hiện có (sau khi khôi phục bảng backup_records quay về cũ), rồi xóa schema public và nạp lại
        List<Map<String, Object>> snapshot = jdbc.queryForList("""
                SELECT backup_code, backup_type, file_path, file_size, checksum, backup_status, created_by,
                       started_at::text AS started_at, finished_at::text AS finished_at,
                       restored_at::text AS restored_at, restored_by, note
                  FROM backup_records ORDER BY backup_id
                """);
        Result r = loadDump(file);
        boolean rolledBack = false;
        if (r.exit() != 0) {
            Result back = loadDump(preFile);
            rolledBack = back.exit() == 0;
            evictConnections();
            reconcile(snapshot);
            system.log(accountId, "RESTORE_FAILED", "BACKUP", id, Map.of("code", code, "rolledBack", rolledBack), null);
            throw new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, "RESTORE_FAILED", "Khôi phục thất bại"
                    + (rolledBack ? " (đã tự quay về dữ liệu trước khi khôi phục)" : " và không quay lại được, hãy khôi phục thủ công bản "
                    + pre.get("code")) + ": " + shorten(r.output()));
        }
        evictConnections();

        // 3) bảng backup_records vừa quay về thời điểm của bản sao lưu: đưa lại các dòng đã chụp và thêm bản ghi cho tệp còn trên đĩa
        reconcile(snapshot);
        jdbc.update("""
                UPDATE backup_records SET restored_at = CURRENT_TIMESTAMP, restored_by = (SELECT account_id FROM accounts WHERE account_id = ?)
                 WHERE file_path = ?
                """, accountId, fileName);
        Map<String, Object> d = new LinkedHashMap<>();
        d.put("code", code);
        d.put("preRestoreBackup", pre.get("code"));
        system.log(accountId, "RESTORE", "BACKUP", id, d, null);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("restored", code);
        out.put("preRestoreBackup", pre.get("code"));
        return out;
    }

    private Result loadDump(Path file) {
        List<String> drop = conn(tool("psql"));
        drop.addAll(List.of("-d", db, "-v", "ON_ERROR_STOP=1", "-c", "DROP SCHEMA public CASCADE; CREATE SCHEMA public;"));
        Result a = run(drop, 120);
        if (a.exit() != 0) {
            return a;
        }
        List<String> cmd = conn(tool("pg_restore"));
        cmd.addAll(List.of("-d", db, "--no-owner", "--exit-on-error", file.toString()));
        return run(cmd, 600);
    }

    private void evictConnections() {
        if (dataSource instanceof HikariDataSource h && h.getHikariPoolMXBean() != null) {
            h.getHikariPoolMXBean().softEvictConnections();
        }
    }

    /**
     * Sau khi nạp lại, bảng backup_records quay về đúng thời điểm của bản sao lưu nên thiếu các bản sao lưu mới hơn.
     * Đưa lại các dòng đã chụp trước khi khôi phục (nếu tệp còn trên đĩa), rồi thêm bản ghi cho tệp .dump nào còn thiếu.
     */
    private void reconcile(List<Map<String, Object>> snapshot) {
        for (Map<String, Object> row : snapshot) {
            Object name = row.get("file_path");
            if (name == null || !Files.exists(dir.resolve(String.valueOf(name)))) {
                continue;
            }
            Integer have = jdbc.queryForObject("SELECT COUNT(*) FROM backup_records WHERE file_path = ?", Integer.class, name);
            if (have != null && have > 0) {
                continue;
            }
            jdbc.update("""
                    INSERT INTO backup_records (backup_code, backup_type, file_path, file_size, checksum, backup_status, created_by,
                                                started_at, finished_at, restored_at, restored_by, note)
                    VALUES (?, ?, ?, ?, ?, ?, (SELECT account_id FROM accounts WHERE account_id = ?),
                            COALESCE(?::timestamp, CURRENT_TIMESTAMP), ?::timestamp, ?::timestamp,
                            (SELECT account_id FROM accounts WHERE account_id = ?), ?)
                    ON CONFLICT (backup_code) DO NOTHING
                    """, row.get("backup_code"), row.get("backup_type"), name, row.get("file_size"), row.get("checksum"),
                    row.get("backup_status"), row.get("created_by"), row.get("started_at"), row.get("finished_at"),
                    row.get("restored_at"), row.get("restored_by"), row.get("note"));
        }
        try (var files = Files.list(dir)) {
            for (Path p : files.filter(f -> f.getFileName().toString().endsWith(".dump")).sorted().toList()) {
                String name = p.getFileName().toString();
                Integer have = jdbc.queryForObject("SELECT COUNT(*) FROM backup_records WHERE file_path = ?", Integer.class, name);
                if (have != null && have > 0) {
                    continue;
                }
                jdbc.update("""
                        INSERT INTO backup_records (backup_code, backup_type, file_path, file_size, checksum, backup_status, finished_at, note)
                        VALUES (?, 'FULL', ?, ?, ?, 'SUCCESS', CURRENT_TIMESTAMP, ?)
                        ON CONFLICT (backup_code) DO NOTHING
                        """, name.substring(0, name.length() - ".dump".length()), name, Files.size(p), sha256(p),
                        "Tệp còn trên máy chủ, nạp lại danh sách sau khi khôi phục");
            }
        } catch (IOException e) {
            // không chặn việc khôi phục chỉ vì không đồng bộ được danh sách
        }
    }
}
