-- =====================================================================
-- 05_triggers.sql
-- Trigger: autocode, account, room, reservation, payment, refund, log
-- =====================================================================

-- ---------------------------------------------------------------------
-- A. TỰ SINH MÃ (BR16, BR46) — [FIX-BUG: NEW.id NULL trong BEFORE INSERT]
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_autocode() RETURNS trigger AS $$
BEGIN
    IF TG_TABLE_NAME = 'reservations' THEN
        IF NEW.reservation_code IS NULL THEN
            NEW.reservation_code := 'RSV' || lpad(
                currval(pg_get_serial_sequence('reservations','reservation_id'))::text,
                8, '0');
        END IF;
    ELSIF TG_TABLE_NAME = 'payments' THEN
        IF NEW.payment_code IS NULL THEN
            NEW.payment_code := 'PAY' || lpad(
                currval(pg_get_serial_sequence('payments','payment_id'))::text,
                8, '0');
        END IF;
    ELSIF TG_TABLE_NAME = 'refunds' THEN
        IF NEW.refund_code IS NULL THEN
            NEW.refund_code := 'RFD' || lpad(
                currval(pg_get_serial_sequence('refunds','refund_id'))::text,
                8, '0');
        END IF;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_code_res BEFORE INSERT ON reservations
    FOR EACH ROW EXECUTE FUNCTION fn_autocode();
CREATE TRIGGER trg_code_pay BEFORE INSERT ON payments
    FOR EACH ROW EXECUTE FUNCTION fn_autocode();
CREATE TRIGGER trg_code_rfd BEFORE INSERT ON refunds
    FOR EACH ROW EXECUTE FUNCTION fn_autocode();

-- ---------------------------------------------------------------------
-- B. TÀI KHOẢN (BR62, UC-19, UC-20)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_account() RETURNS trigger AS $$
DECLARE v_role VARCHAR(50);
BEGIN
    SELECT role_name INTO v_role FROM roles WHERE role_id = NEW.role_id;
    IF v_role = 'CUSTOMER' AND NEW.customer_id IS NULL THEN
        RAISE EXCEPTION 'Tài khoản vai trò CUSTOMER phải gắn với khách hàng';
    ELSIF v_role <> 'CUSTOMER' AND NEW.employee_id IS NULL THEN
        RAISE EXCEPTION 'Tài khoản vai trò % phải gắn với nhân viên', v_role;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_account
BEFORE INSERT OR UPDATE OF role_id, customer_id, employee_id ON accounts
FOR EACH ROW EXECUTE FUNCTION fn_check_account();

CREATE OR REPLACE FUNCTION fn_log_account_change() RETURNS trigger AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        PERFORM fn_log_activity('ACCOUNT_CREATED','accounts',NEW.account_id,
            jsonb_build_object('role_id',NEW.role_id,'username',NEW.username));
    ELSIF NEW.role_id <> OLD.role_id OR NEW.account_status <> OLD.account_status THEN
        PERFORM fn_log_activity('ACCOUNT_UPDATED','accounts',NEW.account_id,
            jsonb_build_object('old_role',OLD.role_id,'new_role',NEW.role_id,
                               'old_status',OLD.account_status,'new_status',NEW.account_status));
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_account AFTER INSERT OR UPDATE ON accounts
    FOR EACH ROW EXECUTE FUNCTION fn_log_account_change();

-- ---------------------------------------------------------------------
-- C. PHÒNG: đổi trạng thái (UC-15)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_room_status() RETURNS trigger AS $$
BEGIN
    IF NEW.room_status <> 'ACTIVE' AND OLD.room_status = 'ACTIVE' THEN
        IF EXISTS (SELECT 1 FROM reservation_rooms
                    WHERE room_id = NEW.room_id
                      AND room_booking_status = 'ACTIVE'
                      AND checkout_date > CURRENT_DATE)
           OR EXISTS (SELECT 1 FROM room_assignments
                       WHERE room_id = NEW.room_id AND assigned_to IS NULL) THEN
            RAISE EXCEPTION
                'Phòng % còn đặt phòng hiệu lực hoặc đang có khách, không thể chuyển sang %',
                NEW.room_number, NEW.room_status;
        END IF;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_room_status BEFORE UPDATE OF room_status ON rooms
    FOR EACH ROW EXECUTE FUNCTION fn_check_room_status();

-- ---------------------------------------------------------------------
-- D. CHI TIẾT ĐẶT PHÒNG (BR14, BR15, BR19, BR20, BR25, TC13-TC15)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_reservation_room() RETURNS trigger AS $$
DECLARE
    v_hotel      BIGINT;
    v_type_hotel BIGINT;
    v_cap        SMALLINT;
    v_room_type  BIGINT;
    v_room_hotel BIGINT;
    v_status     VARCHAR(20);
    v_total      INT;
    v_peak       INT;
BEGIN
    SELECT hotel_id INTO v_hotel FROM reservations
     WHERE reservation_id = NEW.reservation_id;
    SELECT hotel_id, capacity INTO v_type_hotel, v_cap FROM room_types
     WHERE room_type_id = NEW.room_type_id;

    IF v_type_hotel <> v_hotel THEN
        RAISE EXCEPTION 'Loại phòng % không thuộc khách sạn của phiếu đặt',
                        NEW.room_type_id;
    END IF;
    IF NEW.guest_count > v_cap THEN
        RAISE EXCEPTION 'Số khách (%) vượt sức chứa tối đa của loại phòng (%)',
                        NEW.guest_count, v_cap;
    END IF;

    IF NEW.room_id IS NOT NULL THEN
        SELECT room_type_id, hotel_id, room_status
          INTO v_room_type, v_room_hotel, v_status
          FROM rooms WHERE room_id = NEW.room_id;
        IF v_room_hotel <> v_hotel THEN
            RAISE EXCEPTION 'Phòng % không thuộc khách sạn của phiếu đặt', NEW.room_id;
        END IF;
        IF v_room_type <> NEW.room_type_id THEN
            RAISE EXCEPTION 'Phòng % không thuộc loại phòng đã chọn', NEW.room_id;
        END IF;
        IF v_status <> 'ACTIVE' AND NEW.room_booking_status = 'ACTIVE' THEN
            RAISE EXCEPTION 'Phòng % đang bảo trì hoặc ngừng hoạt động, không thể đặt',
                            NEW.room_id;
        END IF;
    END IF;

    -- Còn phòng theo LOẠI trong từng đêm?
    IF NEW.room_booking_status = 'ACTIVE' THEN
        PERFORM pg_advisory_xact_lock(NEW.room_type_id);
        SELECT count(*) INTO v_total FROM rooms
         WHERE room_type_id = NEW.room_type_id AND room_status = 'ACTIVE';
        SELECT COALESCE(max(c), 0) INTO v_peak FROM (
            SELECT d::date AS night, count(rr.*) AS c
              FROM generate_series(NEW.checkin_date,
                                   NEW.checkout_date - 1,
                                   interval '1 day') d
              LEFT JOIN reservation_rooms rr
                     ON rr.room_type_id = NEW.room_type_id
                    AND rr.room_booking_status = 'ACTIVE'
                    AND rr.reservation_room_id IS DISTINCT FROM NEW.reservation_room_id
                    AND d::date >= rr.checkin_date
                    AND d::date <  rr.checkout_date
             GROUP BY d) s;
        IF v_peak + 1 > v_total THEN
            RAISE EXCEPTION 'Đã hết phòng loại % trong khoảng % - %',
                            NEW.room_type_id, NEW.checkin_date, NEW.checkout_date;
        END IF;
    END IF;

    -- BR25: giá chốt = giá hiệu lực tại thời điểm đặt
    IF TG_OP = 'INSERT' AND NEW.nightly_price IS NULL THEN
        NEW.nightly_price := fn_room_price(NEW.room_type_id, NEW.checkin_date);
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_reservation_room
BEFORE INSERT OR UPDATE OF room_id, room_type_id, guest_count,
        checkin_date, checkout_date, room_booking_status
ON reservation_rooms
FOR EACH ROW EXECUTE FUNCTION fn_check_reservation_room();

-- ---------------------------------------------------------------------
-- E. ĐỒNG BỘ NGÀY PHIẾU ĐẶT THEO PHÒNG (TC03)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_sync_reservation_dates() RETURNS trigger AS $$
BEGIN
    UPDATE reservations r
       SET expected_checkin  = x.mn,
           expected_checkout = x.mx
      FROM (
          SELECT min(checkin_date) mn, max(checkout_date) mx
            FROM reservation_rooms
           WHERE reservation_id = NEW.reservation_id
             AND room_booking_status <> 'CANCELLED'
      ) x
     WHERE r.reservation_id = NEW.reservation_id
       AND x.mn IS NOT NULL
       AND (r.expected_checkin <> x.mn OR r.expected_checkout <> x.mx);
    RETURN NULL;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_sync_res_dates
AFTER INSERT OR UPDATE OF checkin_date, checkout_date, room_booking_status
ON reservation_rooms
FOR EACH ROW EXECUTE FUNCTION fn_sync_reservation_dates();

-- ---------------------------------------------------------------------
-- F. PHÂN PHÒNG THỰC TẾ (BR15, TC14)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_assignment() RETURNS trigger AS $$
DECLARE
    v_status VARCHAR(20);
    v_hotel BIGINT;
    v_res_hotel BIGINT;
    v_cap SMALLINT;
    v_guests SMALLINT;
BEGIN
    SELECT r.room_status, r.hotel_id, t.capacity
      INTO v_status, v_hotel, v_cap
      FROM rooms r JOIN room_types t USING (room_type_id)
     WHERE r.room_id = NEW.room_id;

    SELECT rs.hotel_id, rr.guest_count
      INTO v_res_hotel, v_guests
      FROM reservation_rooms rr
      JOIN reservations rs USING (reservation_id)
     WHERE rr.reservation_room_id = NEW.reservation_room_id;

    IF TG_OP = 'INSERT' OR NEW.room_id <> OLD.room_id THEN
        IF v_status <> 'ACTIVE' THEN
            RAISE EXCEPTION
                'Không thể phân phòng đang bảo trì/ngừng hoạt động (room_id=%)',
                NEW.room_id;
        END IF;
        IF v_hotel <> v_res_hotel THEN
            RAISE EXCEPTION 'Phòng % không thuộc khách sạn của phiếu đặt', NEW.room_id;
        END IF;
        IF v_guests > v_cap THEN
            RAISE EXCEPTION 'Phòng % không đủ sức chứa cho % khách',
                            NEW.room_id, v_guests;
        END IF;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_assignment
BEFORE INSERT OR UPDATE ON room_assignments
FOR EACH ROW EXECUTE FUNCTION fn_check_assignment();

-- ---------------------------------------------------------------------
-- G. NGƯỜI LƯU TRÚ KHÔNG VƯỢT SỨC CHỨA (BR20, TC15)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_guest_capacity() RETURNS trigger AS $$
DECLARE v_cap SMALLINT; v_cnt INT;
BEGIN
    SELECT t.capacity INTO v_cap
      FROM reservation_rooms rr
      JOIN room_types t USING (room_type_id)
     WHERE rr.reservation_room_id = NEW.reservation_room_id;

    SELECT count(*) INTO v_cnt FROM reservation_guests
     WHERE reservation_room_id = NEW.reservation_room_id
       AND reservation_guest_id IS DISTINCT FROM NEW.reservation_guest_id;

    IF v_cnt + 1 > v_cap THEN
        RAISE EXCEPTION 'Số người lưu trú (%) vượt sức chứa tối đa của phòng (%)',
                        v_cnt + 1, v_cap;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_guest_capacity
BEFORE INSERT OR UPDATE OF reservation_room_id ON reservation_guests
FOR EACH ROW EXECUTE FUNCTION fn_check_guest_capacity();

-- ---------------------------------------------------------------------
-- H. VÒNG ĐỜI TRẠNG THÁI ĐƠN (BR24, BR26, BR39, TC18)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validate_status_transition() RETURNS trigger AS $$
BEGIN
    IF NEW.reservation_status = OLD.reservation_status THEN
        RETURN NEW;
    END IF;

    IF NOT (
        (OLD.reservation_status = 'PENDING'
             AND NEW.reservation_status IN ('CONFIRMED','CANCELLED'))
     OR (OLD.reservation_status = 'CONFIRMED'
             AND NEW.reservation_status IN ('CHECKED_IN','CANCELLED','NO_SHOW'))
     OR (OLD.reservation_status = 'CHECKED_IN'
             AND NEW.reservation_status = 'COMPLETED')
    ) THEN
        IF NEW.reservation_status = 'CANCELLED' THEN
            RAISE EXCEPTION
                'Chỉ được hủy đặt phòng trước khi nhận phòng (trạng thái hiện tại: %)',
                OLD.reservation_status;
        END IF;
        RAISE EXCEPTION 'Không được chuyển trạng thái đặt phòng từ % sang %',
                        OLD.reservation_status, NEW.reservation_status;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_status
BEFORE UPDATE OF reservation_status ON reservations
FOR EACH ROW EXECUTE FUNCTION fn_validate_status_transition();

-- ---------------------------------------------------------------------
-- I. HỦY / NO_SHOW → GIẢI PHÓNG QUỸ PHÒNG (BR27, BR44, TC07, TC08)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_release_rooms() RETURNS trigger AS $$
BEGIN
    UPDATE reservation_rooms SET room_booking_status = 'CANCELLED'
     WHERE reservation_id = NEW.reservation_id
       AND room_booking_status = 'ACTIVE';
    RETURN NULL;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_release_rooms
AFTER UPDATE OF reservation_status ON reservations
FOR EACH ROW
WHEN (NEW.reservation_status IN ('CANCELLED','NO_SHOW')
      AND OLD.reservation_status IS DISTINCT FROM NEW.reservation_status)
EXECUTE FUNCTION fn_release_rooms();

-- ---------------------------------------------------------------------
-- J. GHI LỊCH SỬ TRẠNG THÁI (BR27, BR63)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_log_reservation_status() RETURNS trigger AS $$
BEGIN
    IF TG_OP = 'INSERT'
       OR NEW.reservation_status IS DISTINCT FROM OLD.reservation_status THEN
        INSERT INTO reservation_status_history
            (reservation_id, old_status, new_status, changed_by, reason)
        VALUES (
            NEW.reservation_id,
            CASE WHEN TG_OP = 'INSERT' THEN NULL ELSE OLD.reservation_status END,
            NEW.reservation_status,
            fn_ctx_int('app.account_id'),
            fn_ctx_text('app.reason')
        );
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_reservation_status
AFTER INSERT OR UPDATE OF reservation_status ON reservations
FOR EACH ROW EXECUTE FUNCTION fn_log_reservation_status();

-- ---------------------------------------------------------------------
-- K. DỊCH VỤ (BR55, BR58, TC20)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_service_usage() RETURNS trigger AS $$
DECLARE
    v_price NUMERIC; v_status VARCHAR(20);
    v_shotel BIGINT; v_rhotel BIGINT;
BEGIN
    SELECT current_price, service_status, hotel_id
      INTO v_price, v_status, v_shotel
      FROM services WHERE service_id = NEW.service_id;

    SELECT rs.hotel_id INTO v_rhotel
      FROM reservation_rooms rr
      JOIN reservations rs USING (reservation_id)
     WHERE rr.reservation_room_id = NEW.reservation_room_id;

    IF v_shotel <> v_rhotel THEN
        RAISE EXCEPTION 'Dịch vụ không thuộc khách sạn của phiếu đặt';
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF v_status <> 'ACTIVE' THEN
            RAISE EXCEPTION 'Dịch vụ đang ngừng cung cấp';
        END IF;
        IF NEW.unit_price IS NULL THEN
            NEW.unit_price := v_price;
        END IF;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_service_usage
BEFORE INSERT OR UPDATE OF service_id, reservation_room_id ON service_usages
FOR EACH ROW EXECUTE FUNCTION fn_check_service_usage();

-- ---------------------------------------------------------------------
-- L. THANH TOÁN (BR45, BR51)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_payment() RETURNS trigger AS $$
DECLARE v_paid NUMERIC; v_refunded NUMERIC;
BEGIN
    IF NEW.payment_status = 'SUCCESS' AND NEW.payment_type <> 'OTHER' THEN
        PERFORM 1 FROM reservations
         WHERE reservation_id = NEW.reservation_id FOR UPDATE;

        SELECT COALESCE(sum(amount),0) INTO v_paid FROM payments
         WHERE reservation_id = NEW.reservation_id
           AND payment_status = 'SUCCESS'
           AND payment_type <> 'OTHER'
           AND payment_id IS DISTINCT FROM NEW.payment_id;

        SELECT COALESCE(sum(f.refund_amount),0) INTO v_refunded
          FROM refunds f JOIN payments p USING (payment_id)
         WHERE p.reservation_id = NEW.reservation_id
           AND f.refund_status = 'SUCCESS'
           AND p.payment_type <> 'OTHER';

        IF v_paid - v_refunded + NEW.amount > fn_reservation_due(NEW.reservation_id) THEN
            RAISE EXCEPTION 'Tổng thanh toán (%) vượt số tiền cần thu (%)',
                v_paid - v_refunded + NEW.amount,
                fn_reservation_due(NEW.reservation_id);
        END IF;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_payment
BEFORE INSERT OR UPDATE OF amount, payment_status, payment_type ON payments
FOR EACH ROW EXECUTE FUNCTION fn_check_payment();

-- ---------------------------------------------------------------------
-- M. HOÀN TIỀN (BR52, BR53, TC19)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_check_refund() RETURNS trigger AS $$
DECLARE v_paid NUMERIC; v_status VARCHAR(20); v_refunded NUMERIC;
BEGIN
    SELECT amount, payment_status INTO v_paid, v_status
      FROM payments WHERE payment_id = NEW.payment_id FOR UPDATE;

    IF v_status <> 'SUCCESS' THEN
        RAISE EXCEPTION 'Chỉ hoàn tiền cho giao dịch thanh toán thành công';
    END IF;

    SELECT COALESCE(sum(refund_amount),0) INTO v_refunded FROM refunds
     WHERE payment_id = NEW.payment_id
       AND refund_status IN ('PENDING','SUCCESS')
       AND refund_id IS DISTINCT FROM NEW.refund_id;

    IF NEW.refund_status IN ('PENDING','SUCCESS')
       AND v_refunded + NEW.refund_amount > v_paid THEN
        RAISE EXCEPTION 'Tổng hoàn tiền (%) vượt số tiền đã thanh toán (%)',
                        v_refunded + NEW.refund_amount, v_paid;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_refund
BEFORE INSERT OR UPDATE ON refunds
FOR EACH ROW EXECUTE FUNCTION fn_check_refund();

-- ---------------------------------------------------------------------
-- N. BẢNG CHỈ ĐỌC / KHÔNG XÓA (BR54, UC-23)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_block_delete() RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION 'Không được xóa dữ liệu trong bảng % (chỉ đổi trạng thái)',
                    TG_TABLE_NAME;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_nodelete_payments BEFORE DELETE ON payments
    FOR EACH ROW EXECUTE FUNCTION fn_block_delete();
CREATE TRIGGER trg_nodelete_refunds  BEFORE DELETE ON refunds
    FOR EACH ROW EXECUTE FUNCTION fn_block_delete();
CREATE TRIGGER trg_nodelete_history  BEFORE DELETE ON reservation_status_history
    FOR EACH ROW EXECUTE FUNCTION fn_block_delete();
CREATE TRIGGER trg_notrunc_payments  BEFORE TRUNCATE ON payments
    FOR EACH STATEMENT EXECUTE FUNCTION fn_block_delete();
CREATE TRIGGER trg_notrunc_refunds   BEFORE TRUNCATE ON refunds
    FOR EACH STATEMENT EXECUTE FUNCTION fn_block_delete();

CREATE OR REPLACE FUNCTION fn_block_modify() RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION 'Bảng % là bảng chỉ đọc, không được sửa/xóa', TG_TABLE_NAME;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_readonly_logs BEFORE UPDATE OR DELETE ON activity_logs
    FOR EACH ROW EXECUTE FUNCTION fn_block_modify();
CREATE TRIGGER trg_readonly_logs_t BEFORE TRUNCATE ON activity_logs
    FOR EACH STATEMENT EXECUTE FUNCTION fn_block_modify();
CREATE TRIGGER trg_readonly_hist BEFORE UPDATE ON reservation_status_history
    FOR EACH ROW EXECUTE FUNCTION fn_block_modify();
