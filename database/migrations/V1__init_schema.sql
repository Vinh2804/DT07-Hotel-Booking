-- =====================================================================
-- HotelCore PMS - He thong quan ly khach san va dat phong (DT07)
-- Flyway migration V1: khoi tao toan bo schema (23 bang) theo tai lieu
-- XAY_DUNG_CSDL (muc "CSDL"), BR01-BR66, UC-01..23.
-- PostgreSQL 14+
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS btree_gist; -- can cho EXCLUDE USING gist (chong trung phong)

-- =====================================================================
-- NHOM 0: DANH MUC GOC (khong phu thuoc bang khac)
-- =====================================================================

CREATE TABLE roles (
    role_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_name    VARCHAR(50) NOT NULL UNIQUE
                 CHECK (role_name IN ('ADMIN','MANAGER','RECEPTIONIST','CUSTOMER')),
    description  TEXT
);

CREATE TABLE hotels (
    hotel_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_code   VARCHAR(20) NOT NULL UNIQUE,
    hotel_name   VARCHAR(150) NOT NULL,
    address      TEXT,
    city         VARCHAR(100),
    phone        VARCHAR(20),
    email        VARCHAR(150),
    hotel_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                 CHECK (hotel_status IN ('ACTIVE','INACTIVE')),
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE customers (
    customer_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name       VARCHAR(150) NOT NULL CHECK (btrim(full_name) <> ''),
    phone           VARCHAR(20) CHECK (phone ~ '^\+?[0-9]{8,15}$'),
    email           VARCHAR(150) CHECK (email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),
    address         TEXT,
    identity_number VARCHAR(30) UNIQUE,
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- BR06*: it nhat 1 phuong thuc lien he hop le
    CONSTRAINT chk_customer_contact CHECK (phone IS NOT NULL OR email IS NOT NULL)
);
-- BR03/BR04: email/phone duy nhat nhung cho phep NULL (unique index rieng, bo qua NULL)
CREATE UNIQUE INDEX uq_customers_email ON customers (lower(email)) WHERE email IS NOT NULL;
CREATE UNIQUE INDEX uq_customers_phone ON customers (phone) WHERE phone IS NOT NULL;

-- =====================================================================
-- NHOM 1: KHACH SAN, LOAI PHONG, PHONG, GIA (BR07-BR15, UC-13..16)
-- =====================================================================

CREATE TABLE room_types (
    room_type_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id     BIGINT NOT NULL REFERENCES hotels (hotel_id),
    type_name    VARCHAR(100) NOT NULL,
    description  TEXT,
    capacity     SMALLINT NOT NULL CHECK (capacity > 0),
    base_price   NUMERIC(15,0) NOT NULL CHECK (base_price > 0),
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_room_types_name UNIQUE (hotel_id, type_name),
    -- can (room_type_id, hotel_id) UNIQUE de rooms co the FK ghep, dam bao phong cung khach san
    CONSTRAINT uq_room_types_id_hotel UNIQUE (room_type_id, hotel_id)
);

CREATE TABLE rooms (
    room_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id     BIGINT NOT NULL REFERENCES hotels (hotel_id),
    room_type_id BIGINT NOT NULL,
    room_number  VARCHAR(20) NOT NULL,
    floor        SMALLINT,
    room_status  VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                 CHECK (room_status IN ('ACTIVE','MAINTENANCE','INACTIVE')),
    note         TEXT,
    CONSTRAINT uq_rooms_number UNIQUE (hotel_id, room_number),
    -- BR10: phong va loai phong phai cung mot khach san
    CONSTRAINT fk_rooms_type_hotel FOREIGN KEY (room_type_id, hotel_id)
        REFERENCES room_types (room_type_id, hotel_id)
);
CREATE INDEX ix_rooms_hotel ON rooms (hotel_id);
CREATE INDEX ix_rooms_type ON rooms (room_type_id);

CREATE TABLE rate_plans (
    rate_plan_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_type_id BIGINT NOT NULL REFERENCES room_types (room_type_id),
    plan_name    VARCHAR(100) NOT NULL,
    price        NUMERIC(15,0) NOT NULL CHECK (price > 0),
    valid_from   DATE NOT NULL,
    valid_to     DATE NOT NULL CHECK (valid_to >= valid_from),
    plan_status  VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                 CHECK (plan_status IN ('ACTIVE','INACTIVE')),
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- chong chong lap thoi gian hieu luc giua cac bang gia ACTIVE cung loai phong
    CONSTRAINT excl_rate_plans_overlap EXCLUDE USING gist (
        room_type_id WITH =,
        daterange(valid_from, valid_to, '[]') WITH &&
    ) WHERE (plan_status = 'ACTIVE')
);

CREATE TABLE services (
    service_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id       BIGINT NOT NULL REFERENCES hotels (hotel_id),
    service_name   VARCHAR(100) NOT NULL,
    description    TEXT,
    unit           VARCHAR(30) NOT NULL,
    current_price  NUMERIC(15,0) NOT NULL CHECK (current_price >= 0),
    service_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                   CHECK (service_status IN ('ACTIVE','INACTIVE')),
    CONSTRAINT uq_services_name UNIQUE (hotel_id, service_name)
);

-- =====================================================================
-- NHOM 2: KHACH HANG, NHAN VIEN, TAI KHOAN (BR01-BR06, BR61-BR62)
-- =====================================================================

CREATE TABLE employees (
    employee_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id        BIGINT REFERENCES hotels (hotel_id), -- NULL = nhan su toan he thong
    full_name       VARCHAR(150) NOT NULL,
    phone           VARCHAR(20),
    email           VARCHAR(150) UNIQUE,
    position        VARCHAR(50) NOT NULL,
    hire_date       DATE,
    employee_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                    CHECK (employee_status IN ('ACTIVE','INACTIVE'))
);

CREATE TABLE accounts (
    account_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id        BIGINT NOT NULL REFERENCES roles (role_id),
    customer_id    BIGINT UNIQUE REFERENCES customers (customer_id),
    employee_id    BIGINT UNIQUE REFERENCES employees (employee_id),
    username       VARCHAR(50) NOT NULL UNIQUE,
    password_hash  TEXT NOT NULL,
    account_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
                   CHECK (account_status IN ('ACTIVE','LOCKED','INACTIVE')),
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    -- BR62: 1 tai khoan chi gan voi dung 1 khach hang HOAC 1 nhan vien
    CONSTRAINT chk_accounts_owner CHECK (num_nonnulls(customer_id, employee_id) = 1)
);

-- BR62: vai tro phai khop voi loai chu so huu (CUSTOMER <-> customer_id, con lai <-> employee_id)
CREATE OR REPLACE FUNCTION trg_fn_accounts_role_match() RETURNS TRIGGER AS $$
DECLARE v_role_name VARCHAR(50);
BEGIN
    SELECT role_name INTO v_role_name FROM roles WHERE role_id = NEW.role_id;
    IF v_role_name = 'CUSTOMER' AND NEW.customer_id IS NULL THEN
        RAISE EXCEPTION 'Tai khoan vai tro CUSTOMER phai gan voi customer_id';
    ELSIF v_role_name <> 'CUSTOMER' AND NEW.employee_id IS NULL THEN
        RAISE EXCEPTION 'Tai khoan vai tro % phai gan voi employee_id', v_role_name;
    END IF;
    RETURN NEW;
END; $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_accounts_role_match
    BEFORE INSERT OR UPDATE ON accounts
    FOR EACH ROW EXECUTE FUNCTION trg_fn_accounts_role_match();

-- =====================================================================
-- NHOM 3: DAT PHONG & LUU TRU (BR16-BR44, BR63-BR64)
-- =====================================================================

CREATE TABLE reservations (
    reservation_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    hotel_id            BIGINT NOT NULL REFERENCES hotels (hotel_id),
    customer_id         BIGINT NOT NULL REFERENCES customers (customer_id),
    employee_id         BIGINT REFERENCES employees (employee_id), -- NULL neu khach dat online (BR64)
    reservation_code    VARCHAR(30) NOT NULL UNIQUE,
    booking_type        VARCHAR(20) NOT NULL CHECK (booking_type IN ('INDIVIDUAL','GROUP')),
    booking_date        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expected_checkin    DATE NOT NULL,
    expected_checkout   DATE NOT NULL CHECK (expected_checkout > expected_checkin),
    reservation_status  VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (reservation_status IN ('PENDING','CONFIRMED','CHECKED_IN','COMPLETED','CANCELLED','NO_SHOW')),
    special_request      TEXT,
    note                 TEXT,
    actual_checkin       TIMESTAMP,
    actual_checkout      TIMESTAMP
);
CREATE INDEX ix_reservations_customer ON reservations (customer_id);
CREATE INDEX ix_reservations_hotel ON reservations (hotel_id);
CREATE INDEX ix_reservations_status ON reservations (reservation_status);

CREATE TABLE reservation_rooms (
    reservation_room_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id       BIGINT NOT NULL REFERENCES reservations (reservation_id),
    room_type_id         BIGINT NOT NULL REFERENCES room_types (room_type_id),
    room_id              BIGINT REFERENCES rooms (room_id), -- NULL neu chua phan phong cu the
    guest_count          SMALLINT NOT NULL CHECK (guest_count > 0),
    nightly_price        NUMERIC(15,0) NOT NULL CHECK (nightly_price >= 0), -- BR25: gia chot, khong hoi to
    checkin_date         DATE NOT NULL,
    checkout_date        DATE NOT NULL CHECK (checkout_date > checkin_date),
    room_booking_status  VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
        CHECK (room_booking_status IN ('ACTIVE','CANCELLED','COMPLETED')),
    -- BR21 / TC01: khong cho 2 doi dat phong hieu luc chong lan lich tren cung 1 phong
    CONSTRAINT excl_reservation_rooms_overlap EXCLUDE USING gist (
        room_id WITH =,
        daterange(checkin_date, checkout_date, '[)') WITH &&
    ) WHERE (room_booking_status = 'ACTIVE' AND room_id IS NOT NULL)
);
CREATE INDEX ix_resv_rooms_reservation ON reservation_rooms (reservation_id);
CREATE INDEX ix_resv_rooms_room ON reservation_rooms (room_id);
CREATE INDEX ix_resv_rooms_dates ON reservation_rooms (checkin_date, checkout_date);

CREATE TABLE room_assignments (
    assignment_id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id  BIGINT NOT NULL REFERENCES reservation_rooms (reservation_room_id),
    room_id              BIGINT NOT NULL REFERENCES rooms (room_id),
    assigned_from        TIMESTAMP NOT NULL,
    assigned_to          TIMESTAMP, -- NULL = dang o
    assigned_by          BIGINT REFERENCES employees (employee_id),
    assignment_note      TEXT,
    -- BR21/BR37: khong cho 2 lan phan phong thuc te chong gio tren cung 1 phong
    CONSTRAINT excl_room_assignments_overlap EXCLUDE USING gist (
        room_id WITH =,
        tsrange(assigned_from, COALESCE(assigned_to, 'infinity'::timestamp), '[)') WITH &&
    )
);
CREATE INDEX ix_room_assign_room ON room_assignments (room_id);

CREATE TABLE reservation_guests (
    reservation_guest_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id  BIGINT NOT NULL REFERENCES reservation_rooms (reservation_room_id),
    full_name            VARCHAR(150) NOT NULL,
    identity_number      VARCHAR(30),
    phone                VARCHAR(20),
    is_representative    BOOLEAN NOT NULL DEFAULT FALSE
);
-- toi da 1 nguoi dai dien cho moi phong dat
CREATE UNIQUE INDEX uq_guest_representative ON reservation_guests (reservation_room_id)
    WHERE is_representative = TRUE;

-- BR20: tong khach luu tru thuc te khong vuot qua suc chua loai phong
CREATE OR REPLACE FUNCTION trg_fn_check_room_capacity() RETURNS TRIGGER AS $$
DECLARE v_capacity SMALLINT; v_count INT; v_rr BIGINT;
BEGIN
    v_rr := COALESCE(NEW.reservation_room_id, OLD.reservation_room_id);
    SELECT rt.capacity INTO v_capacity
      FROM reservation_rooms rr JOIN room_types rt ON rt.room_type_id = rr.room_type_id
     WHERE rr.reservation_room_id = v_rr;
    SELECT count(*) INTO v_count FROM reservation_guests WHERE reservation_room_id = v_rr;
    IF v_count > v_capacity THEN
        RAISE EXCEPTION 'So khach luu tru (%) vuot suc chua toi da (%) cua phong', v_count, v_capacity;
    END IF;
    RETURN NULL;
END; $$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_check_room_capacity
    AFTER INSERT OR UPDATE ON reservation_guests
    FOR EACH ROW EXECUTE FUNCTION trg_fn_check_room_capacity();

CREATE TABLE reservation_contacts (
    contact_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id  BIGINT NOT NULL REFERENCES reservations (reservation_id),
    employee_id     BIGINT NOT NULL REFERENCES employees (employee_id),
    contact_time    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    contact_method  VARCHAR(20) NOT NULL,
    contact_result  VARCHAR(30) NOT NULL,
    note            TEXT
);

CREATE TABLE reservation_change_requests (
    request_id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id  BIGINT NOT NULL REFERENCES reservation_rooms (reservation_room_id),
    request_type         VARCHAR(20) NOT NULL CHECK (request_type IN ('EXTENSION','ROOM_CHANGE')),
    old_checkout         DATE,
    requested_checkout   DATE,
    old_room_id          BIGINT REFERENCES rooms (room_id),
    proposed_room_id     BIGINT REFERENCES rooms (room_id),
    request_status       VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (request_status IN ('PENDING','PROPOSED','APPROVED','REJECTED','CANCELLED')),
    price_difference     NUMERIC(15,0) NOT NULL DEFAULT 0,
    customer_notified    BOOLEAN NOT NULL DEFAULT FALSE,
    request_time         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    processed_by         BIGINT REFERENCES employees (employee_id),
    processed_at         TIMESTAMP,
    note                 TEXT
);

CREATE TABLE reservation_status_history (
    history_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id  BIGINT NOT NULL REFERENCES reservations (reservation_id),
    old_status      VARCHAR(20),
    new_status      VARCHAR(20) NOT NULL,
    changed_by      BIGINT REFERENCES accounts (account_id),
    changed_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reason          TEXT
);

-- BR54/BR63: nhat ky trang thai chi duoc them, khong duoc sua/xoa
CREATE OR REPLACE FUNCTION trg_fn_block_write() RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION '% bi khoa: khong duoc sua hoac xoa ban ghi lich su/nhat ky', TG_TABLE_NAME;
END; $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_status_history_readonly
    BEFORE UPDATE OR DELETE ON reservation_status_history
    FOR EACH ROW EXECUTE FUNCTION trg_fn_block_write();

-- =====================================================================
-- NHOM 4: THANH TOAN, HOAN TIEN (BR46-BR54)
-- =====================================================================

CREATE TABLE payments (
    payment_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id  BIGINT NOT NULL REFERENCES reservations (reservation_id),
    employee_id     BIGINT REFERENCES employees (employee_id), -- NULL neu khach thanh toan online (BR64)
    payment_code    VARCHAR(50) NOT NULL UNIQUE,
    amount          NUMERIC(15,0) NOT NULL CHECK (amount > 0),
    payment_method  VARCHAR(20) NOT NULL,
    payment_type    VARCHAR(20) NOT NULL
        CHECK (payment_type IN ('DEPOSIT','ROOM_PAYMENT','SERVICE_PAYMENT','OTHER')),
    payment_status  VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (payment_status IN ('PENDING','SUCCESS','FAILED','CANCELLED')),
    payment_time    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note            TEXT
);
CREATE INDEX ix_payments_reservation ON payments (reservation_id);

CREATE TABLE refunds (
    refund_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    payment_id     BIGINT NOT NULL REFERENCES payments (payment_id),
    employee_id    BIGINT REFERENCES employees (employee_id),
    refund_code    VARCHAR(50) NOT NULL UNIQUE,
    refund_amount  NUMERIC(15,0) NOT NULL CHECK (refund_amount > 0),
    -- Gia tri gia dinh (tai lieu chua liet ke day du); dieu chinh neu nhom co danh sach khac
    refund_status  VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (refund_status IN ('PENDING','COMPLETED','REJECTED')),
    refund_time    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reason         TEXT
);

-- BR52/BR53: giao dich goc phai SUCCESS, tong hoan tien khong vuot qua so da thu
CREATE OR REPLACE FUNCTION trg_fn_check_refund() RETURNS TRIGGER AS $$
DECLARE v_status VARCHAR(20); v_amount NUMERIC(15,0); v_already NUMERIC(15,0);
BEGIN
    SELECT payment_status, amount INTO v_status, v_amount FROM payments WHERE payment_id = NEW.payment_id;
    IF v_status IS DISTINCT FROM 'SUCCESS' THEN
        RAISE EXCEPTION 'Chi duoc hoan tien cho giao dich thanh toan co trang thai SUCCESS';
    END IF;
    SELECT COALESCE(SUM(refund_amount),0) INTO v_already FROM refunds
     WHERE payment_id = NEW.payment_id AND refund_id <> COALESCE(NEW.refund_id,-1)
       AND refund_status <> 'REJECTED';
    IF v_already + NEW.refund_amount > v_amount THEN
        RAISE EXCEPTION 'Tong tien hoan (%) vuot qua so tien da thanh toan (%)', v_already + NEW.refund_amount, v_amount;
    END IF;
    RETURN NEW;
END; $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_refunds_check
    BEFORE INSERT OR UPDATE ON refunds
    FOR EACH ROW EXECUTE FUNCTION trg_fn_check_refund();

-- =====================================================================
-- NHOM 5: DICH VU, SU CO (BR55-BR60)
-- =====================================================================

CREATE TABLE service_usages (
    usage_id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_room_id   BIGINT NOT NULL REFERENCES reservation_rooms (reservation_room_id),
    service_id            BIGINT NOT NULL REFERENCES services (service_id),
    employee_id           BIGINT REFERENCES employees (employee_id),
    quantity               NUMERIC(10,2) NOT NULL CHECK (quantity > 0),
    unit_price             NUMERIC(15,0) CHECK (unit_price >= 0), -- co the bo trong, trigger se tu lay
    usage_time             TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    note                   TEXT
);

-- BR58: tu dong lay current_price neu unit_price de trong luc ghi nhan
CREATE OR REPLACE FUNCTION trg_fn_service_usage_price() RETURNS TRIGGER AS $$
BEGIN
    IF NEW.unit_price IS NULL THEN
        SELECT current_price INTO NEW.unit_price FROM services
         WHERE service_id = NEW.service_id AND service_status = 'ACTIVE';
        IF NEW.unit_price IS NULL THEN
            RAISE EXCEPTION 'Dich vu % khong ton tai hoac dang ngung cung cap', NEW.service_id;
        END IF;
    END IF;
    RETURN NEW;
END; $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_service_usage_price
    BEFORE INSERT ON service_usages
    FOR EACH ROW EXECUTE FUNCTION trg_fn_service_usage_price();

CREATE TABLE incident_reports (
    incident_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id       BIGINT NOT NULL REFERENCES reservations (reservation_id),
    reservation_room_id  BIGINT REFERENCES reservation_rooms (reservation_room_id),
    reported_by          BIGINT REFERENCES employees (employee_id),
    incident_type        VARCHAR(30) NOT NULL
        CHECK (incident_type IN ('DAMAGE','COMPLAINT','SPECIAL_REQUEST','SECURITY','OTHER')),
    severity             VARCHAR(10) NOT NULL DEFAULT 'LOW' CHECK (severity IN ('LOW','MEDIUM','HIGH')),
    description          TEXT NOT NULL,
    incident_status      VARCHAR(20) NOT NULL DEFAULT 'OPEN'
        CHECK (incident_status IN ('OPEN','IN_PROGRESS','RESOLVED','CLOSED')),
    reported_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_by          BIGINT REFERENCES employees (employee_id),
    resolved_at          TIMESTAMP,
    resolution_note      TEXT
);

-- =====================================================================
-- NHOM 6: BAN GIAO CA (BR66, TC21)
-- =====================================================================

CREATE TABLE handover_records (
    handover_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reservation_id   BIGINT NOT NULL REFERENCES reservations (reservation_id),
    handed_by        BIGINT NOT NULL REFERENCES employees (employee_id),
    received_by      BIGINT REFERENCES employees (employee_id),
    handover_time    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    received_at      TIMESTAMP,
    handover_status  VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (handover_status IN ('PENDING','RECEIVED','CANCELLED')),
    note             TEXT,
    CONSTRAINT chk_handover_diff_person CHECK (received_by IS NULL OR received_by <> handed_by),
    CONSTRAINT chk_handover_received_complete CHECK (
        handover_status <> 'RECEIVED' OR (received_by IS NOT NULL AND received_at IS NOT NULL)
    )
);

-- =====================================================================
-- NHOM 7: QUAN TRI HE THONG (UC-19..23, MT10)
-- =====================================================================

CREATE TABLE activity_logs (
    log_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id   BIGINT REFERENCES accounts (account_id),
    action       VARCHAR(50) NOT NULL,
    entity_type  VARCHAR(50),
    entity_id    BIGINT,
    detail       JSONB,
    ip_address   INET,
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- UC-23: nhat ky chi doc - chan UPDATE/DELETE/TRUNCATE
CREATE TRIGGER trg_activity_logs_readonly
    BEFORE UPDATE OR DELETE ON activity_logs
    FOR EACH ROW EXECUTE FUNCTION trg_fn_block_write();

CREATE TRIGGER trg_activity_logs_no_truncate
    BEFORE TRUNCATE ON activity_logs
    FOR EACH STATEMENT EXECUTE FUNCTION trg_fn_block_write();

CREATE TABLE backup_records (
    backup_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    backup_code    VARCHAR(50) NOT NULL UNIQUE,
    backup_type    VARCHAR(20) NOT NULL DEFAULT 'FULL' CHECK (backup_type IN ('FULL','INCREMENTAL')),
    file_path      TEXT,
    file_size      BIGINT CHECK (file_size IS NULL OR file_size >= 0),
    checksum       VARCHAR(128),
    backup_status  VARCHAR(20) NOT NULL DEFAULT 'RUNNING' CHECK (backup_status IN ('RUNNING','SUCCESS','FAILED')),
    created_by     BIGINT REFERENCES accounts (account_id),
    started_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    finished_at    TIMESTAMP,
    restored_at    TIMESTAMP,
    restored_by    BIGINT REFERENCES accounts (account_id),
    note           TEXT,
    -- UC-22: chi duoc ghi nhan khoi phuc tu ban sao luu SUCCESS
    CONSTRAINT chk_backup_restore_success CHECK (
        restored_at IS NULL OR backup_status = 'SUCCESS'
    )
);

-- =====================================================================
-- Het V1
-- =====================================================================
