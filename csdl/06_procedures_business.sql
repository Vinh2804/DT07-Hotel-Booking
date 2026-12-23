-- =====================================================================
-- 06_procedures_business.sql
-- Procedures & functions nghiệp vụ — đã tích hợp fix BUG-1/4, ISSUE-1..5
-- =====================================================================

-- ---------------------------------------------------------------------
-- 0. NGỮ CẢNH
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_set_context(
    p_account BIGINT, p_reason TEXT DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM set_config('app.account_id', COALESCE(p_account::text, ''), true);
    PERFORM set_config('app.reason', COALESCE(p_reason, ''), true);
END $$;

-- ---------------------------------------------------------------------
-- 1. ĐĂNG KÝ KHÁCH HÀNG (UC-01, TC11)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_register_customer(
    p_full_name TEXT, p_phone TEXT, p_email TEXT, p_identity TEXT,
    p_username TEXT, p_password_hash TEXT)
RETURNS BIGINT AS $$
DECLARE v_cus BIGINT; v_acc BIGINT;
BEGIN
    INSERT INTO customers(full_name, phone, email, identity_number)
    VALUES (p_full_name, p_phone, p_email, p_identity)
    RETURNING customer_id INTO v_cus;

    INSERT INTO accounts(role_id, customer_id, username, password_hash)
    VALUES (
        (SELECT role_id FROM roles WHERE role_name = 'CUSTOMER'),
        v_cus, p_username, p_password_hash
    )
    RETURNING account_id INTO v_acc;
    RETURN v_acc;
END $$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 2. TẠO PHIẾU ĐẶT (UC-04, TC02) — [FIX-BUG-4]
-- ---------------------------------------------------------------------
-- [FIX-BUG-4] Bản gốc không validate p_rooms NULL/rỗng → tạo được
--             reservation không có phòng nào. Bổ sung kiểm tra.
CREATE OR REPLACE FUNCTION fn_create_reservation(
    p_hotel BIGINT, p_customer BIGINT, p_employee BIGINT, p_type TEXT,
    p_checkin DATE, p_checkout DATE, p_rooms JSONB,
    p_special_request TEXT DEFAULT NULL)
RETURNS BIGINT AS $$
DECLARE v_res BIGINT; r JSONB; v_n INT;
BEGIN
    IF p_rooms IS NULL OR jsonb_typeof(p_rooms) <> 'array' THEN
        RAISE EXCEPTION 'Danh sách phòng đặt phải là JSON array';
    END IF;
    v_n := jsonb_array_length(p_rooms);
    IF v_n = 0 THEN
        RAISE EXCEPTION 'Danh sách phòng đặt không được rỗng';
    END IF;

    IF p_type = 'INDIVIDUAL' AND v_n <> 1 THEN
        RAISE EXCEPTION 'Đặt phòng cá nhân chỉ gồm đúng 1 phòng';
    ELSIF p_type = 'GROUP' AND v_n < 2 THEN
        RAISE EXCEPTION 'Đặt phòng theo đoàn phải gồm từ 2 phòng trở lên';
    END IF;

    INSERT INTO reservations(hotel_id, customer_id, employee_id,
                             booking_type, expected_checkin, expected_checkout,
                             special_request)
    VALUES (p_hotel, p_customer, p_employee, p_type,
            p_checkin, p_checkout, p_special_request)
    RETURNING reservation_id INTO v_res;

    FOR r IN SELECT * FROM jsonb_array_elements(p_rooms) LOOP
        INSERT INTO reservation_rooms
            (reservation_id, room_type_id, room_id, guest_count,
             checkin_date, checkout_date)
        VALUES (
            v_res,
            (r->>'room_type_id')::bigint,
            NULLIF(r->>'room_id','')::bigint,
            (r->>'guest_count')::smallint,
            COALESCE((r->>'checkin')::date, p_checkin),
            COALESCE((r->>'checkout')::date, p_checkout)
        );
    END LOOP;

    PERFORM fn_log_activity('RESERVATION_CREATED','reservations',v_res,
                            jsonb_build_object('rooms',v_n));
    RETURN v_res;
END $$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 3. XÁC NHẬN ĐẶT PHÒNG (UC-16)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_confirm_reservation(
    p_res BIGINT, p_employee BIGINT, p_account BIGINT DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    CALL sp_set_context(p_account, 'Xác nhận đặt phòng');
    UPDATE reservations
       SET reservation_status = 'CONFIRMED',
           employee_id = COALESCE(employee_id, p_employee)
     WHERE reservation_id = p_res;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Không tìm thấy phiếu đặt %', p_res;
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- 4. HỦY ĐẶT PHÒNG (UC-05, TC07, TC18, TC22) — [FIX ISSUE-4, ISSUE-5]
-- ---------------------------------------------------------------------
-- [ISSUE-4] Tự hủy các change_request còn treo khi hủy đơn
-- [ISSUE-5] Validate refund_amount khi có p_refund_payment
CREATE OR REPLACE PROCEDURE sp_cancel_reservation(
    p_res BIGINT, p_reason TEXT, p_account BIGINT,
    p_employee BIGINT DEFAULT NULL,
    p_refund_payment BIGINT DEFAULT NULL,
    p_refund_amount NUMERIC DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT COALESCE(fn_can_access_reservation(p_account, p_res), FALSE) THEN
        RAISE EXCEPTION 'Không có quyền thao tác trên phiếu đặt % (403)',
                        p_res USING ERRCODE = '42501';
    END IF;

    CALL sp_set_context(p_account, p_reason);
    UPDATE reservations SET reservation_status = 'CANCELLED'
     WHERE reservation_id = p_res;

    -- [ISSUE-4] dọn change requests còn treo
    UPDATE reservation_change_requests
       SET request_status = 'CANCELLED',
           processed_by   = p_employee,
           processed_at   = now(),
           note = COALESCE(note,'') || ' [Tự hủy theo đơn]'
     WHERE request_status IN ('PENDING','PROPOSED')
       AND reservation_room_id IN (
           SELECT reservation_room_id FROM reservation_rooms
            WHERE reservation_id = p_res);

    -- [ISSUE-5] validate + insert refund
    IF p_refund_payment IS NOT NULL THEN
        IF p_refund_amount IS NULL OR p_refund_amount <= 0 THEN
            RAISE EXCEPTION 'Phải truyền refund_amount > 0 khi hoàn tiền';
        END IF;
        INSERT INTO refunds(payment_id, employee_id, refund_amount,
                            refund_status, reason)
        VALUES (p_refund_payment, p_employee, p_refund_amount,
                'SUCCESS', 'Hoàn cọc khi hủy: ' || COALESCE(p_reason,''));
    END IF;

    PERFORM fn_log_activity('RESERVATION_CANCELLED','reservations',p_res,
                            jsonb_build_object('reason', p_reason));
END $$;

-- ---------------------------------------------------------------------
-- 5. HỦY RIÊNG 1 PHÒNG TRONG ĐOÀN — [NEW: ISSUE-2]
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_cancel_room_from_reservation(
    p_rr BIGINT, p_reason TEXT, p_employee BIGINT,
    p_account BIGINT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE v_rr reservation_rooms;
BEGIN
    SELECT * INTO v_rr FROM reservation_rooms
     WHERE reservation_room_id = p_rr
       AND room_booking_status = 'ACTIVE'
       FOR UPDATE;

    IF v_rr.reservation_room_id IS NULL THEN
        RAISE EXCEPTION 'Chi tiết phòng % không còn hiệu lực', p_rr;
    END IF;

    CALL sp_set_context(p_account, p_reason);

    UPDATE reservation_rooms SET room_booking_status = 'CANCELLED'
     WHERE reservation_room_id = p_rr;

    -- Hủy các change request gắn với phòng này
    UPDATE reservation_change_requests
       SET request_status = 'CANCELLED',
           processed_by   = p_employee,
           processed_at   = now(),
           note = COALESCE(note,'') || ' [Tự hủy theo phòng]'
     WHERE reservation_room_id = p_rr
       AND request_status IN ('PENDING','PROPOSED');

    -- Lưu ý: KHÔNG tự xóa service_usages — cần business rule rõ ràng
    -- (xem ghi chú ISSUE-2). Nếu dịch vụ chưa phục vụ → caller chủ động
    -- xóa; nếu đã phục vụ → giữ nguyên để tính tiền.

    PERFORM fn_log_activity('ROOM_CANCELLED', 'reservation_rooms', p_rr,
        jsonb_build_object('reason', p_reason, 'by', p_employee));
END $$;

-- ---------------------------------------------------------------------
-- 6. THÊM NGƯỜI LƯU TRÚ — [NEW: ISSUE-1]
-- ---------------------------------------------------------------------
-- [ISSUE-1] sp_check_in yêu cầu phải có ít nhất 1 guest có identity_number,
--           nhưng bản gốc thiếu procedure để thêm guest. Bổ sung.
CREATE OR REPLACE FUNCTION fn_add_reservation_guest(
    p_rr BIGINT, p_full_name TEXT,
    p_identity TEXT DEFAULT NULL, p_phone TEXT DEFAULT NULL,
    p_is_representative BOOLEAN DEFAULT FALSE)
RETURNS BIGINT AS $$
DECLARE v_id BIGINT;
BEGIN
    -- Trigger trg_check_guest_capacity sẽ chặn nếu vượt capacity
    -- Nếu đánh dấu đại diện → bỏ đại diện cũ trước (unique index)
    IF p_is_representative THEN
        UPDATE reservation_guests SET is_representative = FALSE
         WHERE reservation_room_id = p_rr AND is_representative;
    END IF;

    INSERT INTO reservation_guests
        (reservation_room_id, full_name, identity_number,
         phone, is_representative)
    VALUES (p_rr, p_full_name, p_identity, p_phone, p_is_representative)
    RETURNING reservation_guest_id INTO v_id;
    RETURN v_id;
END $$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 7. PHÂN PHÒNG CỤ THỂ
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_assign_room(
    p_rr BIGINT, p_room BIGINT, p_employee BIGINT)
LANGUAGE plpgsql AS $$
DECLARE v_type BIGINT;
BEGIN
    SELECT room_type_id INTO v_type FROM rooms WHERE room_id = p_room;
    IF v_type IS NULL THEN
        RAISE EXCEPTION 'Phòng % không tồn tại', p_room;
    END IF;

    UPDATE reservation_rooms
       SET room_id = p_room, room_type_id = v_type
     WHERE reservation_room_id = p_rr
       AND room_booking_status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Chi tiết đặt phòng % không còn hiệu lực', p_rr;
    END IF;

    PERFORM fn_log_activity('ROOM_ASSIGNED','reservation_rooms',p_rr,
        jsonb_build_object('room_id',p_room,'by',p_employee));
END $$;

-- ---------------------------------------------------------------------
-- 8. CHECK-IN (UC-09, BR39-BR41)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_check_in(
    p_res BIGINT, p_employee BIGINT, p_account BIGINT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_status VARCHAR(20);
    v_now TIMESTAMP := clock_timestamp();
    rr RECORD;
BEGIN
    SELECT reservation_status INTO v_status FROM reservations
     WHERE reservation_id = p_res FOR UPDATE;

    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Không tìm thấy phiếu đặt %', p_res;
    END IF;
    IF v_status <> 'CONFIRMED' THEN
        RAISE EXCEPTION 'Chỉ đặt phòng đã xác nhận mới được nhận phòng (hiện tại: %)',
                        v_status;
    END IF;

    FOR rr IN
        SELECT * FROM reservation_rooms
         WHERE reservation_id = p_res
           AND room_booking_status = 'ACTIVE'
    LOOP
        IF rr.room_id IS NULL THEN
            RAISE EXCEPTION 'Chi tiết đặt phòng % chưa được phân phòng cụ thể',
                            rr.reservation_room_id;
        END IF;
        IF NOT EXISTS (
            SELECT 1 FROM reservation_guests
             WHERE reservation_room_id = rr.reservation_room_id
               AND identity_number IS NOT NULL
        ) THEN
            RAISE EXCEPTION
                'Phải xác minh giấy tờ ít nhất một người lưu trú ở chi tiết đặt phòng %',
                rr.reservation_room_id;                                       -- BR40
        END IF;
        INSERT INTO room_assignments
            (reservation_room_id, room_id, assigned_from, assigned_by)
        VALUES (rr.reservation_room_id, rr.room_id, v_now, p_employee);
    END LOOP;

    CALL sp_set_context(p_account, 'Nhận phòng');
    UPDATE reservations
       SET reservation_status = 'CHECKED_IN',
           actual_checkin     = v_now,
           employee_id        = COALESCE(p_employee, employee_id)
     WHERE reservation_id = p_res;
    PERFORM fn_log_activity('CHECK_IN','reservations',p_res);
END $$;

-- ---------------------------------------------------------------------
-- 9. CHECK-OUT (UC-10, BR42-BR43, TC10) — [FIX-BUG-3]
-- ---------------------------------------------------------------------
-- [FIX-BUG-3] v_net trước đây tính cả payment_type='OTHER' → có thể pass
--             check-out khi khách chưa trả tiền phòng (chỉ trả phụ thu).
--             Nay loại OTHER khỏi v_net (khớp logic fn_check_payment).
CREATE OR REPLACE PROCEDURE sp_check_out(
    p_res BIGINT, p_employee BIGINT, p_account BIGINT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_status VARCHAR(20);
    v_now TIMESTAMP := clock_timestamp();
    v_due NUMERIC;
    v_net NUMERIC;
BEGIN
    SELECT reservation_status INTO v_status FROM reservations
     WHERE reservation_id = p_res FOR UPDATE;

    IF v_status IS DISTINCT FROM 'CHECKED_IN' THEN
        RAISE EXCEPTION 'Chỉ đặt phòng đang lưu trú mới được trả phòng (hiện tại: %)',
                        v_status;
    END IF;

    v_due := fn_reservation_due(p_res);

    -- [FIX-BUG-3] loại payment_type = 'OTHER' khỏi v_net
    SELECT
        COALESCE(sum(amount) FILTER (
            WHERE payment_status = 'SUCCESS' AND payment_type <> 'OTHER'), 0)
      - COALESCE((
            SELECT sum(f.refund_amount)
              FROM refunds f JOIN payments p USING (payment_id)
             WHERE p.reservation_id = p_res
               AND f.refund_status = 'SUCCESS'
               AND p.payment_type <> 'OTHER'
        ), 0)
      INTO v_net
      FROM payments WHERE reservation_id = p_res;

    IF v_net < v_due THEN
        RAISE EXCEPTION 'Còn phải thu % trước khi trả phòng (tổng % - đã thanh toán %)',
                        v_due - v_net, v_due, v_net;
    END IF;

    UPDATE room_assignments SET assigned_to = v_now
     WHERE assigned_to IS NULL
       AND reservation_room_id IN (
           SELECT reservation_room_id FROM reservation_rooms
            WHERE reservation_id = p_res);

    UPDATE reservation_rooms SET room_booking_status = 'COMPLETED'
     WHERE reservation_id = p_res AND room_booking_status = 'ACTIVE';

    CALL sp_set_context(p_account, 'Trả phòng');
    UPDATE reservations
       SET reservation_status = 'COMPLETED',
           actual_checkout    = v_now
     WHERE reservation_id = p_res;
    PERFORM fn_log_activity('CHECK_OUT','reservations',p_res);
END $$;

-- ---------------------------------------------------------------------
-- 10. NO-SHOW (BR44, TC08)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_mark_no_show(
    p_res BIGINT, p_employee BIGINT, p_account BIGINT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE v_checkin DATE;
BEGIN
    SELECT expected_checkin INTO v_checkin FROM reservations
     WHERE reservation_id = p_res;
    IF v_checkin IS NULL THEN
        RAISE EXCEPTION 'Không tìm thấy phiếu đặt %', p_res;
    END IF;
    IF v_checkin >= CURRENT_DATE THEN
        RAISE EXCEPTION 'Chưa quá hạn nhận phòng (ngày nhận dự kiến %)', v_checkin;
    END IF;

    CALL sp_set_context(p_account, 'Khách không đến nhận phòng');
    UPDATE reservations
       SET reservation_status = 'NO_SHOW',
           employee_id = COALESCE(employee_id, p_employee)
     WHERE reservation_id = p_res;
    PERFORM fn_log_activity('NO_SHOW','reservations',p_res);
END $$;

-- Cron / @Scheduled
CREATE OR REPLACE FUNCTION fn_auto_no_show(p_grace_days INT DEFAULT 1)
RETURNS INT AS $$
DECLARE v_n INT;
BEGIN
    PERFORM set_config('app.reason', 'Tự động: quá hạn nhận phòng', true);
    WITH u AS (
        UPDATE reservations SET reservation_status = 'NO_SHOW'
         WHERE reservation_status = 'CONFIRMED'
           AND expected_checkin + p_grace_days <= CURRENT_DATE
        RETURNING 1
    )
    SELECT count(*) INTO v_n FROM u;
    RETURN v_n;
END $$ LANGUAGE plpgsql;

-- ---------------------------------------------------------------------
-- 11. ĐỔI NGÀY Ở (UC-06, TC03) — [FIX ISSUE-3]
-- ---------------------------------------------------------------------
-- [ISSUE-3] Bản gốc để PostgreSQL tự ném exclusion_violation với
--           message khó hiểu. Nay check trước bằng fn_room_is_free.
CREATE OR REPLACE PROCEDURE sp_change_stay_dates(
    p_rr BIGINT, p_new_in DATE, p_new_out DATE,
    p_account BIGINT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE v_status VARCHAR(20); v_room BIGINT;
BEGIN
    SELECT rs.reservation_status, rr.room_id
      INTO v_status, v_room
      FROM reservation_rooms rr JOIN reservations rs USING (reservation_id)
     WHERE rr.reservation_room_id = p_rr;

    IF v_status NOT IN ('PENDING','CONFIRMED') THEN
        RAISE EXCEPTION 'Chỉ được đổi ngày khi chưa nhận phòng (trạng thái: %)',
                        v_status;
    END IF;
    IF p_new_out <= p_new_in THEN
        RAISE EXCEPTION 'Ngày trả phòng phải sau ngày nhận phòng';
    END IF;

    -- [ISSUE-3] kiểm tra khả dụng trước khi UPDATE
    IF v_room IS NOT NULL
       AND NOT fn_room_is_free(v_room, p_new_in, p_new_out, p_rr) THEN
        RAISE EXCEPTION 'Khoảng % - % đã có khách khác đặt phòng này',
                        p_new_in, p_new_out;
    END IF;

    UPDATE reservation_rooms
       SET checkin_date = p_new_in, checkout_date = p_new_out
     WHERE reservation_room_id = p_rr
       AND room_booking_status = 'ACTIVE';

    PERFORM fn_log_activity('STAY_DATES_CHANGED','reservation_rooms',p_rr,
        jsonb_build_object('checkin',p_new_in,'checkout',p_new_out));
END $$;

-- ---------------------------------------------------------------------
-- 12. GIA HẠN / ĐỔI PHÒNG (UC-06, UC-20, UC-21, TC05, TC06, TC17)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_request_extension(
    p_rr BIGINT, p_new_checkout DATE, p_note TEXT DEFAULT NULL)
RETURNS BIGINT AS $$
DECLARE
    v_room BIGINT; v_out DATE; v_id BIGINT; v_conflict BOOLEAN;
BEGIN
    SELECT room_id, checkout_date INTO v_room, v_out
      FROM reservation_rooms
     WHERE reservation_room_id = p_rr AND room_booking_status = 'ACTIVE';
    IF v_out IS NULL THEN
        RAISE EXCEPTION 'Chi tiết đặt phòng % không còn hiệu lực', p_rr;
    END IF;

    v_conflict := v_room IS NOT NULL
                  AND NOT fn_room_is_free(v_room, v_out, p_new_checkout, p_rr);

    INSERT INTO reservation_change_requests
        (reservation_room_id, request_type, old_checkout, requested_checkout,
         old_room_id, note)
    VALUES (p_rr, 'EXTENSION', v_out, p_new_checkout, v_room,
            CASE WHEN v_conflict
                 THEN 'XUNG ĐỘT LỊCH: cần đề xuất chuyển phòng. '
                 ELSE '' END || COALESCE(p_note,''))
    RETURNING request_id INTO v_id;
    RETURN v_id;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_request_room_change(
    p_rr BIGINT, p_note TEXT DEFAULT NULL)
RETURNS BIGINT AS $$
    INSERT INTO reservation_change_requests
        (reservation_room_id, request_type, old_room_id, note)
    SELECT reservation_room_id, 'ROOM_CHANGE', room_id, p_note
      FROM reservation_rooms
     WHERE reservation_room_id = p_rr AND room_booking_status = 'ACTIVE'
    RETURNING request_id;
$$ LANGUAGE sql;

CREATE OR REPLACE PROCEDURE sp_propose_room_change(
    p_request BIGINT, p_proposed_room BIGINT, p_employee BIGINT,
    p_price_diff NUMERIC DEFAULT 0, p_notified BOOLEAN DEFAULT TRUE)
LANGUAGE plpgsql AS $$
DECLARE
    q reservation_change_requests;
    rr reservation_rooms;
    v_from DATE; v_to DATE;
    v_status VARCHAR(20);
    v_cap SMALLINT;
    v_hotel BIGINT; v_rhotel BIGINT;
BEGIN
    SELECT * INTO q FROM reservation_change_requests
     WHERE request_id = p_request FOR UPDATE;
    IF q.request_status NOT IN ('PENDING','PROPOSED') THEN
        RAISE EXCEPTION 'Yêu cầu % đã được xử lý (%)', p_request, q.request_status;
    END IF;

    SELECT * INTO rr FROM reservation_rooms
     WHERE reservation_room_id = q.reservation_room_id;

    SELECT r.room_status, t.capacity, r.hotel_id
      INTO v_status, v_cap, v_hotel
      FROM rooms r JOIN room_types t USING (room_type_id)
     WHERE r.room_id = p_proposed_room;
    SELECT hotel_id INTO v_rhotel FROM reservations
     WHERE reservation_id = rr.reservation_id;

    IF v_status <> 'ACTIVE' THEN
        RAISE EXCEPTION 'Phòng đề xuất không ở trạng thái ACTIVE';
    END IF;
    IF v_cap < rr.guest_count THEN
        RAISE EXCEPTION 'Phòng đề xuất không đủ sức chứa';
    END IF;
    IF v_hotel <> v_rhotel THEN
        RAISE EXCEPTION 'Phòng đề xuất không thuộc khách sạn của phiếu đặt';
    END IF;

    v_from := GREATEST(rr.checkin_date, CURRENT_DATE);
    v_to   := COALESCE(q.requested_checkout, rr.checkout_date);
    IF NOT fn_room_is_free(p_proposed_room, v_from, v_to, rr.reservation_room_id) THEN
        RAISE EXCEPTION 'Phòng đề xuất không còn trống trong khoảng % - %',
                        v_from, v_to;                                        -- BR33
    END IF;
    IF p_price_diff <> 0 AND NOT p_notified THEN
        RAISE EXCEPTION 'Phải thông báo chênh lệch giá cho khách trước khi đề xuất (BR38)';
    END IF;

    UPDATE reservation_change_requests
       SET request_type     = 'ROOM_CHANGE',
           proposed_room_id = p_proposed_room,
           request_status   = 'PROPOSED',
           price_difference = p_price_diff,
           customer_notified= p_notified,
           processed_by     = p_employee
     WHERE request_id = p_request;
END $$;

CREATE OR REPLACE PROCEDURE sp_resolve_change_request(
    p_request BIGINT, p_accept BOOLEAN, p_employee BIGINT,
    p_note TEXT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    q reservation_change_requests;
    rr reservation_rooms;
    v_res_status VARCHAR(20);
    v_new_type BIGINT;
    v_from DATE;
    v_now TIMESTAMP := clock_timestamp();
BEGIN
    SELECT * INTO q FROM reservation_change_requests
     WHERE request_id = p_request FOR UPDATE;
    IF q.request_id IS NULL THEN
        RAISE EXCEPTION 'Không tìm thấy yêu cầu %', p_request;
    END IF;
    IF q.request_status NOT IN ('PENDING','PROPOSED') THEN
        RAISE EXCEPTION 'Yêu cầu % đã được xử lý (%)', p_request, q.request_status;
    END IF;

    IF NOT p_accept THEN
        UPDATE reservation_change_requests
           SET request_status = 'REJECTED',
               processed_by   = p_employee,
               processed_at   = v_now,
               note = COALESCE(p_note, note)
         WHERE request_id = p_request;
        RETURN;                                                              -- BR35
    END IF;

    SELECT * INTO rr FROM reservation_rooms
     WHERE reservation_room_id = q.reservation_room_id FOR UPDATE;
    SELECT reservation_status INTO v_res_status FROM reservations
     WHERE reservation_id = rr.reservation_id;

    IF rr.room_booking_status <> 'ACTIVE'
       OR v_res_status NOT IN ('PENDING','CONFIRMED','CHECKED_IN') THEN
        RAISE EXCEPTION 'Đặt phòng không còn hiệu lực để thay đổi';
    END IF;

    IF q.request_status = 'PROPOSED' THEN
        IF q.price_difference <> 0 AND NOT q.customer_notified THEN
            RAISE EXCEPTION 'Chưa thông báo chênh lệch giá cho khách (BR38)';
        END IF;
        v_from := GREATEST(rr.checkin_date, CURRENT_DATE);
        IF NOT fn_room_is_free(
                q.proposed_room_id, v_from,
                COALESCE(q.requested_checkout, rr.checkout_date),
                rr.reservation_room_id) THEN
            RAISE EXCEPTION 'Phòng đề xuất đã bị đặt, cần đề xuất phương án khác (BR36)';
        END IF;
        SELECT room_type_id INTO v_new_type FROM rooms
         WHERE room_id = q.proposed_room_id;

        IF v_res_status = 'CHECKED_IN' THEN
            UPDATE room_assignments SET assigned_to = v_now
             WHERE reservation_room_id = rr.reservation_room_id
               AND assigned_to IS NULL;
            INSERT INTO room_assignments
                (reservation_room_id, room_id, assigned_from,
                 assigned_by, assignment_note)
            VALUES (rr.reservation_room_id, q.proposed_room_id, v_now,
                    p_employee, 'Đổi phòng giữa kỳ, yêu cầu ' || p_request);
        END IF;

        UPDATE reservation_rooms
           SET room_id       = q.proposed_room_id,
               room_type_id  = v_new_type,
               checkout_date = COALESCE(q.requested_checkout, checkout_date)
         WHERE reservation_room_id = rr.reservation_room_id;
    ELSE
        IF rr.room_id IS NOT NULL
           AND NOT fn_room_is_free(rr.room_id, rr.checkout_date,
                                   q.requested_checkout, rr.reservation_room_id) THEN
            RAISE EXCEPTION 'Gia hạn xung đột với lịch đặt khác; hãy đề xuất đổi phòng (sp_propose_room_change)';
        END IF;
        UPDATE reservation_rooms
           SET checkout_date = q.requested_checkout
         WHERE reservation_room_id = rr.reservation_room_id;
    END IF;

    UPDATE reservation_change_requests
       SET request_status = 'APPROVED',
           processed_by   = p_employee,
           processed_at   = v_now,
           note = COALESCE(p_note, note)
     WHERE request_id = p_request;
    PERFORM fn_log_activity('CHANGE_APPROVED','reservation_change_requests',p_request);
END $$;

-- ---------------------------------------------------------------------
-- 13. THANH TOÁN / DỊCH VỤ (UC-07, UC-11, UC-12, UC-18)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_record_payment(
    p_res BIGINT, p_employee BIGINT, p_amount NUMERIC,
    p_method TEXT, p_type TEXT, p_status TEXT DEFAULT 'SUCCESS')
RETURNS BIGINT AS $$
    INSERT INTO payments
        (reservation_id, employee_id, amount, payment_method,
         payment_type, payment_status)
    VALUES (p_res, p_employee, p_amount, p_method, p_type, p_status)
    RETURNING payment_id;
$$ LANGUAGE sql;

CREATE OR REPLACE FUNCTION fn_add_service_usage(
    p_rr BIGINT, p_service BIGINT, p_qty NUMERIC, p_employee BIGINT)
RETURNS BIGINT AS $$
    INSERT INTO service_usages
        (reservation_room_id, service_id, employee_id, quantity)
    VALUES (p_rr, p_service, p_employee, p_qty)
    RETURNING usage_id;
$$ LANGUAGE sql;

-- ---------------------------------------------------------------------
-- 14. BÀN GIAO CA (BR66, TC21)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_receive_handover(
    p_handover BIGINT, p_receiver BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE handover_records
       SET handover_status = 'RECEIVED',
           received_by     = p_receiver,
           received_at     = now()
     WHERE handover_id = p_handover
       AND handover_status = 'PENDING';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Phiếu bàn giao % không ở trạng thái chờ tiếp nhận',
                        p_handover;
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- 15. BACKUP / RESTORE (UC-21, UC-22)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_start_backup(
    p_account BIGINT, p_type TEXT DEFAULT 'FULL')
RETURNS BIGINT AS $$
    INSERT INTO backup_records(backup_code, backup_type, created_by)
    VALUES (
        'BK' || to_char(now(),'YYYYMMDDHH24MISS') || '_' ||
            substr(md5(random()::text),1,4),
        p_type, p_account)
    RETURNING backup_id;
$$ LANGUAGE sql;

CREATE OR REPLACE PROCEDURE sp_finish_backup(
    p_backup BIGINT, p_ok BOOLEAN, p_path TEXT,
    p_size BIGINT, p_checksum TEXT)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE backup_records
       SET backup_status = CASE WHEN p_ok THEN 'SUCCESS' ELSE 'FAILED' END,
           file_path = p_path,
           file_size = p_size,
           checksum  = p_checksum,
           finished_at = now()
     WHERE backup_id = p_backup
       AND backup_status = 'RUNNING';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Bản sao lưu % không ở trạng thái RUNNING', p_backup;
    END IF;
END $$;

CREATE OR REPLACE PROCEDURE sp_log_restore(
    p_backup BIGINT, p_account BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE backup_records
       SET restored_at = now(), restored_by = p_account
     WHERE backup_id = p_backup AND backup_status = 'SUCCESS';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Chỉ khôi phục từ bản sao lưu thành công';
    END IF;
    PERFORM set_config('app.account_id', p_account::text, true);
    PERFORM fn_log_activity('RESTORE','backup_records',p_backup);
END $$;

-- ---------------------------------------------------------------------
-- 16. QUẢN TRỊ TÀI KHOẢN (UC-19) — [NEW]
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_lock_account(p_account_id BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE accounts SET account_status = 'LOCKED'
     WHERE account_id = p_account_id AND account_status = 'ACTIVE';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tài khoản % không ACTIVE', p_account_id;
    END IF;
    PERFORM fn_log_activity('LOCK_ACCOUNT','accounts',p_account_id);
END $$;

CREATE OR REPLACE PROCEDURE sp_unlock_account(p_account_id BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE accounts SET account_status = 'ACTIVE'
     WHERE account_id = p_account_id AND account_status = 'LOCKED';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tài khoản % không LOCKED', p_account_id;
    END IF;
    PERFORM fn_log_activity('UNLOCK_ACCOUNT','accounts',p_account_id);
END $$;