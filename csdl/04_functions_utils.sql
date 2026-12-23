-- =====================================================================
-- 04_functions_utils.sql
-- Hàm tiện ích: ngữ cảnh, log, giá, khả dụng phòng, phân quyền
-- =====================================================================

-- ---------------------------------------------------------------------
-- A. NGỮ CẢNH & LOG
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_ctx_int(p_key TEXT) RETURNS BIGINT AS $$
    SELECT NULLIF(current_setting(p_key, true), '')::BIGINT;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_ctx_text(p_key TEXT) RETURNS TEXT AS $$
    SELECT NULLIF(current_setting(p_key, true), '');
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_log_activity(
    p_action TEXT, p_entity TEXT, p_id BIGINT, p_detail JSONB DEFAULT NULL)
RETURNS VOID AS $$
    INSERT INTO activity_logs(account_id, action, entity_type, entity_id, detail)
    VALUES (fn_ctx_int('app.account_id'), p_action, p_entity, p_id, p_detail);
$$ LANGUAGE sql;

-- ---------------------------------------------------------------------
-- B. GIÁ PHÒNG (BR14)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_room_price(p_room_type BIGINT, p_date DATE)
RETURNS NUMERIC AS $$
    SELECT COALESCE(
        (SELECT price FROM rate_plans
          WHERE room_type_id = p_room_type AND plan_status = 'ACTIVE'
            AND p_date BETWEEN valid_from AND valid_to
          LIMIT 1),
        (SELECT base_price FROM room_types WHERE room_type_id = p_room_type));
$$ LANGUAGE sql STABLE;

-- ---------------------------------------------------------------------
-- C. KHẢ DỤNG PHÒNG (BR21, BR29, BR33)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_room_is_free(
    p_room BIGINT, p_from DATE, p_to DATE, p_ignore BIGINT DEFAULT NULL)
RETURNS BOOLEAN AS $$
    SELECT NOT EXISTS (
        SELECT 1 FROM reservation_rooms rr
         WHERE rr.room_id = p_room AND rr.room_booking_status = 'ACTIVE'
           AND rr.reservation_room_id IS DISTINCT FROM p_ignore
           AND daterange(rr.checkin_date, rr.checkout_date, '[)')
               && daterange(p_from, p_to, '[)')
    ) AND NOT EXISTS (
        SELECT 1 FROM room_assignments ra
         WHERE ra.room_id = p_room
           AND ra.reservation_room_id IS DISTINCT FROM p_ignore
           AND tsrange(ra.assigned_from, ra.assigned_to, '[)')
               && tsrange(p_from::timestamp, p_to::timestamp, '[)')
    );
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_available_rooms(
    p_from DATE, p_to DATE,
    p_hotel BIGINT DEFAULT NULL,
    p_room_type BIGINT DEFAULT NULL,
    p_guests INT DEFAULT NULL)
RETURNS TABLE (
    room_id BIGINT, hotel_id BIGINT, room_number VARCHAR,
    type_name VARCHAR, capacity SMALLINT, price NUMERIC
) AS $$
    SELECT r.room_id, r.hotel_id, r.room_number,
           t.type_name, t.capacity,
           fn_room_price(t.room_type_id, p_from)
      FROM rooms r JOIN room_types t USING (room_type_id)
     WHERE p_to > p_from
       AND r.room_status = 'ACTIVE'
       AND (p_hotel IS NULL OR r.hotel_id = p_hotel)
       AND (p_room_type IS NULL OR r.room_type_id = p_room_type)
       AND (p_guests IS NULL OR t.capacity >= p_guests)
       AND fn_room_is_free(r.room_id, p_from, p_to)
     ORDER BY r.room_number;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_suggest_rooms(
    p_reservation_room BIGINT, p_from DATE, p_to DATE)
RETURNS TABLE (
    room_id BIGINT, room_number VARCHAR,
    type_name VARCHAR, capacity SMALLINT, price NUMERIC
) AS $$
    SELECT r.room_id, r.room_number, t.type_name,
           t.capacity, fn_room_price(t.room_type_id, p_from)
      FROM reservation_rooms rr
      JOIN reservations rs ON rs.reservation_id = rr.reservation_id
      JOIN rooms r ON r.hotel_id = rs.hotel_id
      JOIN room_types t ON t.room_type_id = r.room_type_id
     WHERE rr.reservation_room_id = p_reservation_room
       AND r.room_status = 'ACTIVE'
       AND t.capacity >= rr.guest_count
       AND r.room_id IS DISTINCT FROM rr.room_id
       AND fn_room_is_free(r.room_id, p_from, p_to, p_reservation_room)
     ORDER BY ABS(t.capacity - rr.guest_count), r.room_number;
$$ LANGUAGE sql STABLE;

-- ---------------------------------------------------------------------
-- D. PHÂN QUYỀN (UC-08, UC-22, TC22)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_can_access_reservation(
    p_account BIGINT, p_res BIGINT)
RETURNS BOOLEAN AS $$
DECLARE
    v_role VARCHAR(50);
    v_customer_id BIGINT;
BEGIN
    SELECT r.role_name, a.customer_id INTO v_role, v_customer_id
      FROM accounts a JOIN roles r USING (role_id)
     WHERE a.account_id = p_account AND a.account_status = 'ACTIVE';

    IF v_role IS NULL THEN
        RETURN FALSE;
    END IF;
    IF v_role = 'CUSTOMER' THEN
        RETURN EXISTS (
            SELECT 1 FROM reservations r
             WHERE r.reservation_id = p_res
               AND r.customer_id = v_customer_id);
    ELSE
        RETURN TRUE;
    END IF;
END $$ LANGUAGE plpgsql STABLE;

CREATE OR REPLACE FUNCTION fn_my_reservations(p_account BIGINT)
RETURNS SETOF reservations AS $$
    SELECT r.* FROM reservations r
      JOIN accounts a ON a.customer_id = r.customer_id
     WHERE a.account_id = p_account
     ORDER BY r.booking_date DESC;
$$ LANGUAGE sql STABLE;

-- ---------------------------------------------------------------------
-- E. TỔNG TIỀN CẦN THU (BR51, BR60) — [FIX-BUG-1]
-- ---------------------------------------------------------------------
-- [FIX-BUG-1] Lọc CANCELLED ở CẢ HAI phần (room + service).
--             Bản gốc chỉ lọc ở phần room → tính nhầm service của
--             phòng đã hủy vào hóa đơn.
CREATE OR REPLACE FUNCTION fn_reservation_due(p_res BIGINT)
RETURNS NUMERIC AS $$
    SELECT
        COALESCE((
            SELECT sum(nightly_price * (checkout_date - checkin_date))
              FROM reservation_rooms
             WHERE reservation_id = p_res
               AND room_booking_status <> 'CANCELLED'
        ), 0)
      + COALESCE((
            SELECT sum(su.quantity * su.unit_price)
              FROM service_usages su
              JOIN reservation_rooms rr USING (reservation_room_id)
             WHERE rr.reservation_id = p_res
               AND rr.room_booking_status <> 'CANCELLED'
        ), 0);
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_test_seed_room_type(
    p_hotel BIGINT, p_name TEXT,
    p_capacity INT DEFAULT 2, p_base NUMERIC DEFAULT 1000000)
RETURNS BIGINT AS $$
DECLARE v_id BIGINT;
BEGIN
    SELECT room_type_id INTO v_id FROM room_types
     WHERE hotel_id = p_hotel AND type_name = p_name;
    IF v_id IS NOT NULL THEN RETURN v_id; END IF;

    INSERT INTO room_types (hotel_id, type_name, capacity, base_price)
    VALUES (p_hotel, p_name, p_capacity::SMALLINT, p_base)
    RETURNING room_type_id INTO v_id;
    RETURN v_id;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_test_cleanup_reservation(p_res BIGINT) RETURNS VOID AS $$
BEGIN
    EXECUTE 'ALTER TABLE reservation_status_history DISABLE TRIGGER trg_nodelete_history';
    EXECUTE 'ALTER TABLE payments                    DISABLE TRIGGER trg_nodelete_payments';
    EXECUTE 'ALTER TABLE refunds                     DISABLE TRIGGER trg_nodelete_refunds';
    DELETE FROM refunds WHERE payment_id IN (SELECT payment_id FROM payments WHERE reservation_id = p_res);
    DELETE FROM payments WHERE reservation_id = p_res;
    DELETE FROM service_usages WHERE reservation_room_id IN (SELECT reservation_room_id FROM reservation_rooms WHERE reservation_id = p_res);
    DELETE FROM room_assignments WHERE reservation_room_id IN (SELECT reservation_room_id FROM reservation_rooms WHERE reservation_id = p_res);
    DELETE FROM reservation_guests WHERE reservation_room_id IN (SELECT reservation_room_id FROM reservation_rooms WHERE reservation_id = p_res);
    DELETE FROM reservation_change_requests WHERE reservation_room_id IN (SELECT reservation_room_id FROM reservation_rooms WHERE reservation_id = p_res);
    DELETE FROM incident_reports WHERE reservation_id = p_res;
    DELETE FROM handover_records WHERE reservation_id = p_res;
    DELETE FROM reservation_contacts WHERE reservation_id = p_res;
    DELETE FROM reservation_rooms WHERE reservation_id = p_res;
    DELETE FROM reservation_status_history WHERE reservation_id = p_res;
    DELETE FROM reservations WHERE reservation_id = p_res;
    EXECUTE 'ALTER TABLE reservation_status_history ENABLE TRIGGER trg_nodelete_history';
    EXECUTE 'ALTER TABLE payments                    ENABLE TRIGGER trg_nodelete_payments';
    EXECUTE 'ALTER TABLE refunds                     ENABLE TRIGGER trg_nodelete_refunds';
EXCEPTION
    WHEN OTHERS THEN
        BEGIN EXECUTE 'ALTER TABLE reservation_status_history ENABLE TRIGGER trg_nodelete_history'; EXCEPTION WHEN OTHERS THEN NULL; END;
        BEGIN EXECUTE 'ALTER TABLE payments ENABLE TRIGGER trg_nodelete_payments'; EXCEPTION WHEN OTHERS THEN NULL; END;
        BEGIN EXECUTE 'ALTER TABLE refunds ENABLE TRIGGER trg_nodelete_refunds'; EXCEPTION WHEN OTHERS THEN NULL; END;
        RAISE;
END $$ LANGUAGE plpgsql;