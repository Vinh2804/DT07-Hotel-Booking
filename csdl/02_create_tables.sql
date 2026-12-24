-- =====================================================================
-- NHÓM 1 – KHÁCH SẠN, LOẠI PHÒNG, PHÒNG, GIÁ            (BR07-BR15, UC-13..16)
-- =====================================================================
CREATE TABLE hotels (                                         -- BR07
    hotel_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_code   VARCHAR(20)  NOT NULL UNIQUE,
    hotel_name   VARCHAR(150) NOT NULL,
    address      TEXT,
    city         VARCHAR(100),
    phone        VARCHAR(20),
    email        VARCHAR(150),
    hotel_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (hotel_status IN ('ACTIVE','INACTIVE')),
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE room_types (                                     -- BR08
    room_type_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id     BIGINT NOT NULL REFERENCES hotels(hotel_id),
    type_name    VARCHAR(100) NOT NULL,
    description  TEXT,
    capacity     SMALLINT NOT NULL CHECK (capacity > 0),      -- BR13
    base_price   NUMERIC(15,0) NOT NULL CHECK (base_price > 0), -- BR14
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_room_type_name UNIQUE (hotel_id, type_name),
    CONSTRAINT uq_room_type_hotel UNIQUE (room_type_id, hotel_id)  -- để rooms tham chiếu cặp (loại, khách sạn)
);

CREATE TABLE rooms (                                          -- BR09-BR12
    room_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id     BIGINT NOT NULL,
    room_type_id BIGINT NOT NULL,
    room_number  VARCHAR(20) NOT NULL,
    floor        SMALLINT,
    room_status  VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                 CHECK (room_status IN ('ACTIVE','MAINTENANCE','INACTIVE')),   -- BR12
    note         TEXT,
    CONSTRAINT uq_room_number UNIQUE (hotel_id, room_number),                    -- BR11
    -- BR10: phòng thuộc đúng một khách sạn VÀ loại phòng phải thuộc cùng khách sạn đó
    CONSTRAINT fk_room_type_hotel FOREIGN KEY (room_type_id, hotel_id)
        REFERENCES room_types(room_type_id, hotel_id)
);

CREATE TABLE rate_plans (                                     -- UC-16: giá theo loại phòng + thời gian
    rate_plan_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_type_id BIGINT NOT NULL REFERENCES room_types(room_type_id),
    plan_name    VARCHAR(100) NOT NULL,
    price        NUMERIC(15,0) NOT NULL CHECK (price > 0),
    valid_from   DATE NOT NULL,
    valid_to     DATE NOT NULL,                               -- áp dụng đến hết ngày valid_to
    plan_status  VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (plan_status IN ('ACTIVE','INACTIVE')),
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_rate_dates CHECK (valid_to >= valid_from),
    -- khoảng hiệu lực rõ ràng: cùng loại phòng không có 2 bảng giá ACTIVE chồng nhau
    CONSTRAINT ex_rate_no_overlap EXCLUDE USING gist (
        room_type_id WITH =, daterange(valid_from, valid_to, '[]') WITH &&
    ) WHERE (plan_status = 'ACTIVE')
);

-- =====================================================================
-- NHÓM 2 – KHÁCH HÀNG, NHÂN VIÊN, TÀI KHOẢN                  (BR01-BR06, BR61-62)
-- =====================================================================
CREATE TABLE customers (
    customer_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,   -- BR01
    full_name       VARCHAR(150) NOT NULL CHECK (btrim(full_name) <> ''), -- BR02
    phone           VARCHAR(20),
    email           VARCHAR(150),
    address         TEXT,
    identity_number VARCHAR(30) UNIQUE,                                 -- BR06
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_customer_contact CHECK (phone IS NOT NULL OR email IS NOT NULL),   -- BR06
    CONSTRAINT ck_customer_phone CHECK (phone IS NULL OR phone ~ '^\+?[0-9]{8,15}$'), -- BR03
    CONSTRAINT ck_customer_email CHECK (email IS NULL OR email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$')
);
CREATE UNIQUE INDEX uq_customers_email ON customers (lower(email)) WHERE email IS NOT NULL;  -- BR04
CREATE UNIQUE INDEX uq_customers_phone ON customers (phone)        WHERE phone IS NOT NULL;  -- BR04

CREATE TABLE employees (
    employee_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,   -- BR61
    hotel_id        BIGINT REFERENCES hotels(hotel_id),                -- NULL = nhân sự toàn hệ thống
    full_name       VARCHAR(150) NOT NULL,
    phone           VARCHAR(20),
    email           VARCHAR(150) UNIQUE,
    position        VARCHAR(50) NOT NULL,
    hire_date       DATE,
    employee_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (employee_status IN ('ACTIVE','INACTIVE'))
);

CREATE TABLE roles (
    role_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_name   VARCHAR(50) NOT NULL UNIQUE CHECK (role_name IN ('ADMIN','MANAGER','RECEPTIONIST','CUSTOMER')),
    description TEXT
);

CREATE TABLE accounts (
    account_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id        BIGINT NOT NULL REFERENCES roles(role_id),
    customer_id    BIGINT UNIQUE REFERENCES customers(customer_id),
    employee_id    BIGINT UNIQUE REFERENCES employees(employee_id),
    username       VARCHAR(50) NOT NULL UNIQUE,
    password_hash  TEXT NOT NULL,        -- băm bcrypt/argon2 ở ứng dụng, KHÔNG lưu mật khẩu thô
    account_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (account_status IN ('ACTIVE','LOCKED','INACTIVE')),
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_account_owner CHECK (num_nonnulls(customer_id, employee_id) = 1)   -- BR62, TC12
);

-- =====================================================================
-- NHÓM 3 – ĐẶT PHÒNG                                         (BR16-BR27)
-- =====================================================================
CREATE TABLE reservations (
    reservation_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id           BIGINT NOT NULL REFERENCES hotels(hotel_id),
    customer_id        BIGINT NOT NULL REFERENCES customers(customer_id),        -- BR17
    employee_id        BIGINT REFERENCES employees(employee_id),                  -- NULL = đặt online (BR64)
    reservation_code   VARCHAR(30) NOT NULL UNIQUE,                               -- BR16 (tự sinh nếu bỏ trống)
    booking_type       VARCHAR(20) NOT NULL CHECK (booking_type IN ('INDIVIDUAL','GROUP')),   -- BR23
    booking_date       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expected_checkin   DATE NOT NULL,
    expected_checkout  DATE NOT NULL,
    reservation_status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                       CHECK (reservation_status IN ('PENDING','CONFIRMED','CHECKED_IN','COMPLETED','CANCELLED','NO_SHOW')),
    special_request    TEXT,
    note               TEXT,
    actual_checkin     TIMESTAMP,                                                  -- BR41
    actual_checkout    TIMESTAMP,                                                  -- BR42
    CONSTRAINT ck_res_dates CHECK (expected_checkout > expected_checkin),          -- BR19, TC16
    CONSTRAINT ck_res_booking_before CHECK (booking_date::date <= expected_checkin), -- BR22
    CONSTRAINT ck_res_actual CHECK (actual_checkout IS NULL OR
                                    (actual_checkin IS NOT NULL AND actual_checkout >= actual_checkin))
);

CREATE TABLE reservation_rooms (
    reservation_room_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id      BIGINT NOT NULL REFERENCES reservations(reservation_id),
    room_type_id        BIGINT NOT NULL REFERENCES room_types(room_type_id),       -- BR18
    room_id             BIGINT REFERENCES rooms(room_id),                          -- NULL = chưa phân phòng
    guest_count         SMALLINT NOT NULL CHECK (guest_count > 0),
    nightly_price       NUMERIC(15,0) NOT NULL CHECK (nightly_price >= 0),         -- BR25: giá chốt (tự lấy từ bảng giá nếu bỏ trống)
    checkin_date        DATE NOT NULL,
    checkout_date       DATE NOT NULL,
    room_booking_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                        CHECK (room_booking_status IN ('ACTIVE','CANCELLED','COMPLETED')),
    CONSTRAINT ck_rr_dates CHECK (checkout_date > checkin_date),                   -- BR19
    CONSTRAINT ex_room_no_overlap EXCLUDE USING gist (                             -- BR21, TC01
        room_id WITH =, daterange(checkin_date, checkout_date, '[)') WITH &&
    ) WHERE (room_id IS NOT NULL AND room_booking_status = 'ACTIVE')
);

CREATE TABLE room_assignments (                                                    -- BR37, TC17
    assignment_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id BIGINT NOT NULL REFERENCES reservation_rooms(reservation_room_id),
    room_id             BIGINT NOT NULL REFERENCES rooms(room_id),
    assigned_from       TIMESTAMP NOT NULL,
    assigned_to         TIMESTAMP,                       -- NULL = đang ở
    assigned_by         BIGINT REFERENCES employees(employee_id),
    assignment_note     TEXT,
    CONSTRAINT ck_assign_time CHECK (assigned_to IS NULL OR assigned_to > assigned_from),
    CONSTRAINT ex_assign_no_overlap EXCLUDE USING gist (                           -- BR21
        room_id WITH =, tsrange(assigned_from, assigned_to, '[)') WITH &&
    )
);

CREATE TABLE reservation_guests (                                                   -- BR40
    reservation_guest_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id  BIGINT NOT NULL REFERENCES reservation_rooms(reservation_room_id),
    full_name            VARCHAR(150) NOT NULL,
    identity_number      VARCHAR(30),
    phone                VARCHAR(20),
    is_representative    BOOLEAN NOT NULL DEFAULT FALSE
);
-- mỗi phòng đặt chỉ có tối đa một người đại diện
CREATE UNIQUE INDEX uq_guest_representative ON reservation_guests(reservation_room_id) WHERE is_representative;

CREATE TABLE reservation_contacts (
    contact_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id BIGINT NOT NULL REFERENCES reservations(reservation_id),
    employee_id    BIGINT NOT NULL REFERENCES employees(employee_id),
    contact_time   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    contact_method VARCHAR(20) NOT NULL,
    contact_result VARCHAR(30) NOT NULL,
    note           TEXT
);

CREATE TABLE reservation_change_requests (                                          -- BR28-BR38
    request_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id BIGINT NOT NULL REFERENCES reservation_rooms(reservation_room_id),
    request_type        VARCHAR(20) NOT NULL CHECK (request_type IN ('EXTENSION','ROOM_CHANGE')),
    old_checkout        DATE,
    requested_checkout  DATE,
    old_room_id         BIGINT REFERENCES rooms(room_id),
    proposed_room_id    BIGINT REFERENCES rooms(room_id),
    -- PROPOSED = lễ tân đã đề xuất, chờ khách phản hồi (BR34). Thêm so với PDF vì TC06 dùng trạng thái này.
    request_status      VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                        CHECK (request_status IN ('PENDING','PROPOSED','APPROVED','REJECTED','CANCELLED')),
    price_difference    NUMERIC(15,0) NOT NULL DEFAULT 0,        -- BR38: chênh lệch/phụ thu
    customer_notified   BOOLEAN NOT NULL DEFAULT FALSE,          -- BR38: đã báo giá mới cho khách
    request_time        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processed_by        BIGINT REFERENCES employees(employee_id),
    processed_at        TIMESTAMP,
    note                TEXT,
    CONSTRAINT ck_change_req CHECK (
        (request_type = 'EXTENSION' AND requested_checkout IS NOT NULL
                                    AND (old_checkout IS NULL OR requested_checkout > old_checkout))
     OR (request_type = 'ROOM_CHANGE'
         AND (request_status NOT IN ('PROPOSED','APPROVED') OR proposed_room_id IS NOT NULL))
    ),
    CONSTRAINT ck_change_processed CHECK (
        request_status IN ('PENDING','PROPOSED') OR processed_at IS NOT NULL
    )
);

CREATE TABLE reservation_status_history (                                           -- BR63
    history_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id BIGINT NOT NULL REFERENCES reservations(reservation_id),
    old_status     VARCHAR(20),
    new_status     VARCHAR(20) NOT NULL,
    changed_by     BIGINT REFERENCES accounts(account_id),
    changed_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reason         TEXT
);

-- =====================================================================
-- NHÓM 4 – THANH TOÁN, HOÀN TIỀN                              (BR46-BR54)
-- =====================================================================
CREATE TABLE payments (
    payment_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id BIGINT NOT NULL REFERENCES reservations(reservation_id),        -- BR47
    employee_id    BIGINT REFERENCES employees(employee_id),                        -- NULL = online (BR64)
    payment_code   VARCHAR(50) NOT NULL UNIQUE,                                     -- BR46 (tự sinh nếu bỏ trống)
    amount         NUMERIC(15,0) NOT NULL CHECK (amount > 0),                       -- BR48
    payment_method VARCHAR(20) NOT NULL,
    payment_type   VARCHAR(20) NOT NULL CHECK (payment_type IN ('DEPOSIT','ROOM_PAYMENT','SERVICE_PAYMENT','OTHER')),
    payment_status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                   CHECK (payment_status IN ('PENDING','SUCCESS','FAILED','CANCELLED')),   -- BR49
    payment_time   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note           TEXT
);

CREATE TABLE refunds (
    refund_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    payment_id    BIGINT NOT NULL REFERENCES payments(payment_id),                  -- BR52
    employee_id   BIGINT REFERENCES employees(employee_id),
    refund_code   VARCHAR(50) NOT NULL UNIQUE,
    refund_amount NUMERIC(15,0) NOT NULL CHECK (refund_amount > 0),
    refund_status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                  CHECK (refund_status IN ('PENDING','SUCCESS','FAILED','CANCELLED')),
    refund_time   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reason        TEXT
);

-- =====================================================================
-- NHÓM 5 – DỊCH VỤ, SỰ CỐ                                     (BR55-BR60)
-- =====================================================================
CREATE TABLE services (
    service_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id       BIGINT NOT NULL REFERENCES hotels(hotel_id),    -- BR55: danh mục riêng từng khách sạn
    service_name   VARCHAR(100) NOT NULL,
    description    TEXT,
    unit           VARCHAR(30) NOT NULL,
    current_price  NUMERIC(15,0) NOT NULL CHECK (current_price >= 0),
    service_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (service_status IN ('ACTIVE','INACTIVE')),
    CONSTRAINT uq_service_name UNIQUE (hotel_id, service_name)
);

CREATE TABLE service_usages (
    usage_id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id BIGINT NOT NULL REFERENCES reservation_rooms(reservation_room_id),   -- BR56
    service_id          BIGINT NOT NULL REFERENCES services(service_id),                      -- BR57
    employee_id         BIGINT REFERENCES employees(employee_id),
    quantity            NUMERIC(10,2) NOT NULL CHECK (quantity > 0),                          -- BR58
    unit_price          NUMERIC(15,0) NOT NULL CHECK (unit_price >= 0),   -- giá chốt (tự lấy current_price nếu bỏ trống)
    usage_time          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note                TEXT
);

CREATE TABLE incident_reports (                                                           -- BR59, MT08
    incident_id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id      BIGINT NOT NULL REFERENCES reservations(reservation_id),
    reservation_room_id BIGINT REFERENCES reservation_rooms(reservation_room_id),
    reported_by         BIGINT REFERENCES employees(employee_id),
    incident_type       VARCHAR(30) NOT NULL
                        CHECK (incident_type IN ('DAMAGE','COMPLAINT','SPECIAL_REQUEST','SECURITY','OTHER')),
    severity            VARCHAR(10) NOT NULL DEFAULT 'LOW' CHECK (severity IN ('LOW','MEDIUM','HIGH')),
    description         TEXT NOT NULL,
    incident_status     VARCHAR(20) NOT NULL DEFAULT 'OPEN'
                        CHECK (incident_status IN ('OPEN','IN_PROGRESS','RESOLVED','CLOSED')),
    reported_at         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_by         BIGINT REFERENCES employees(employee_id),
    resolved_at         TIMESTAMP,
    resolution_note     TEXT,
    CONSTRAINT ck_incident_resolved CHECK (
        incident_status NOT IN ('RESOLVED','CLOSED') OR (resolved_at IS NOT NULL AND resolved_by IS NOT NULL))
);

-- =====================================================================
-- NHÓM 6 – BÀN GIAO CA                                        (BR66, TC21)
-- =====================================================================
CREATE TABLE handover_records (
    handover_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id  BIGINT NOT NULL REFERENCES reservations(reservation_id),
    handed_by       BIGINT NOT NULL REFERENCES employees(employee_id),
    received_by     BIGINT REFERENCES employees(employee_id),
    handover_time   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    received_at     TIMESTAMP,                     -- thời điểm xác nhận tiếp nhận
    handover_status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
                    CHECK (handover_status IN ('PENDING','RECEIVED','CANCELLED')),
    note            TEXT,
    CONSTRAINT ck_handover_received CHECK (
        handover_status <> 'RECEIVED' OR (received_by IS NOT NULL AND received_at IS NOT NULL)),
    CONSTRAINT ck_handover_diff CHECK (received_by IS NULL OR received_by <> handed_by)
);

-- =====================================================================
-- NHÓM 7 – QUẢN TRỊ HỆ THỐNG                                  (UC-19..23, MT10)
-- =====================================================================
CREATE TABLE activity_logs (                       -- UC-23: chỉ đọc (xem trigger bên dưới)
    log_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id  BIGINT REFERENCES accounts(account_id),
    action      VARCHAR(50) NOT NULL,
    entity_type VARCHAR(50),
    entity_id   BIGINT,
    detail      JSONB,
    ip_address  INET,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE backup_records (                      -- UC-21, UC-22
    backup_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    backup_code   VARCHAR(50) NOT NULL UNIQUE,
    backup_type   VARCHAR(20) NOT NULL DEFAULT 'FULL' CHECK (backup_type IN ('FULL','INCREMENTAL')),
    file_path     TEXT,
    file_size     BIGINT CHECK (file_size IS NULL OR file_size >= 0),
    checksum      VARCHAR(128),                    -- dùng kiểm tra toàn vẹn trước khi khôi phục
    backup_status VARCHAR(20) NOT NULL DEFAULT 'RUNNING'
                  CHECK (backup_status IN ('RUNNING','SUCCESS','FAILED')),
    created_by    BIGINT REFERENCES accounts(account_id),
    started_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    finished_at   TIMESTAMP,
    restored_at   TIMESTAMP,
    restored_by   BIGINT REFERENCES accounts(account_id),
    note          TEXT,
    CONSTRAINT ck_backup_time CHECK (finished_at IS NULL OR finished_at >= started_at),
    CONSTRAINT ck_backup_restore CHECK (restored_at IS NULL OR (backup_status = 'SUCCESS' AND restored_by IS NOT NULL))
);