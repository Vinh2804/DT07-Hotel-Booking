package com.hotelcore.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.hotelcore.exception.ApiException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.function.Supplier;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * BR06: cùng Idempotency-Key và cùng nội dung chỉ thực hiện một lần, lần sau trả lại đúng kết quả cũ;
 * cùng khóa nhưng khác nội dung trả 422. Khóa tư vấn (advisory lock) của PostgreSQL làm các yêu cầu cùng khóa chạy lần lượt.
 * Không có tiêu đề Idempotency-Key thì chạy bình thường.
 */
@Service
public class IdempotencyService {

    private final JdbcTemplate jdbc;
    private final ObjectMapper mapper;

    public IdempotencyService(JdbcTemplate jdbc, ObjectMapper mapper) {
        this.jdbc = jdbc;
        this.mapper = mapper;
    }

    @Transactional
    public <T> T execute(Long accountId, String operation, String key, Object request, Class<T> type, Supplier<T> action) {
        if (key == null || key.isBlank()) {
            return action.get();
        }
        String k = key.trim();
        if (k.length() > 100) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_IDEMPOTENCY_KEY", "Idempotency-Key tối đa 100 ký tự");
        }
        jdbc.queryForList("SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", accountId + ":" + operation + ":" + k);
        String hash = hash(operation, request);
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT request_hash, response_body FROM idempotency_keys WHERE account_id = ? AND operation = ? AND idem_key = ?",
                accountId, operation, k);
        if (!rows.isEmpty()) {
            Map<String, Object> row = rows.get(0);
            if (!hash.equals(String.valueOf(row.get("request_hash")).trim())) {
                throw new ApiException(HttpStatus.UNPROCESSABLE_ENTITY, "IDEMPOTENCY_KEY_REUSED",
                        "Idempotency-Key này đã dùng cho một yêu cầu có nội dung khác");
            }
            try {
                return mapper.readValue(String.valueOf(row.get("response_body")), type);
            } catch (Exception e) {
                throw new IllegalStateException("Không đọc được kết quả đã lưu của Idempotency-Key", e);
            }
        }
        T result = action.get();
        try {
            jdbc.update("INSERT INTO idempotency_keys (account_id, operation, idem_key, request_hash, response_body) VALUES (?, ?, ?, ?, ?)",
                    accountId, operation, k, hash, mapper.writeValueAsString(result));
        } catch (com.fasterxml.jackson.core.JsonProcessingException e) {
            throw new IllegalStateException("Không lưu được kết quả của Idempotency-Key", e);
        }
        return result;
    }

    private String hash(String operation, Object request) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] d = md.digest((operation + "|" + mapper.writeValueAsString(request)).getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(d);
        } catch (Exception e) {
            throw new IllegalStateException("Không tính được mã băm yêu cầu", e);
        }
    }
}
