-- BR06: lưu kết quả của các yêu cầu có tiêu đề Idempotency-Key (đặt phòng, thanh toán)
CREATE TABLE idempotency_keys (
    account_id     BIGINT      NOT NULL REFERENCES accounts (account_id),
    operation      VARCHAR(40) NOT NULL,
    idem_key       VARCHAR(100) NOT NULL,
    request_hash   CHAR(64)    NOT NULL,
    response_body  TEXT        NOT NULL,
    created_at     TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (account_id, operation, idem_key)
);
