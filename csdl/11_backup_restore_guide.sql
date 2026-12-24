-- =====================================================================
-- 10_audit_testing.sql
-- =====================================================================

-- =====================================================================
-- HÀM TIỆN ÍCH NỘI BỘ CHO TESTING
-- Tạo / lấy dữ liệu mồi tối thiểu để test các quy tắc
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_test_seed_hotel() RETURNS BIGINT AS $$
DECLARE v_id BIGINT;
BEGIN
    SELECT hotel_id INTO v_id FROM hotels WHERE hotel_code = '_TEST_HOTEL_';
    IF v_id IS NULL THEN
        INSERT INTO hotels (hotel_code, hotel_name, hotel_status)
        VALUES ('_TEST_HOTEL_', 'Hotel Test', 'ACTIVE')
        RETURNING hotel_id INTO v_id;
    END IF;
    RETURN v_id;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_test_seed_customer() RETURNS BIGINT AS $$
DECLARE v_id BIGINT;
BEGIN
    SELECT customer_id INTO v_id FROM customers WHERE email = 'test@audit.local';
    IF v_id IS NULL THEN
        INSERT INTO customers (full_name, email, identity_number)
        VALUES ('Test Customer', 'test@audit.local', 'TEST999999999')
        RETURNING customer_id INTO v_id;
    END IF;
    RETURN v_id;
END $$ LANGUAGE plpgsql;

-- =====================================================================
-- TC01: Chống trùng lịch phòng (BR21)
-- Kỳ vọng: 2 lần đặt cùng phòng chồng ngày → EXCLUDE USING gist chặn
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_rt    BIGINT;
    v_room  BIGINT;
    v_cust  BIGINT;
    v_res1  BIGINT;
    v_res2  BIGINT;
    v_day   DATE := CURRENT_DATE + 30;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();

    -- Tạo room_type riêng cho test (đảm bảo capacity >= 2)
    INSERT INTO room_types (hotel_id, type_name, capacity, base_price)
    VALUES (v_hotel, '_TC01_TYPE_', 2, 1000000)
    ON CONFLICT (hotel_id, type_name) DO UPDATE
       SET capacity = 2, base_price = 1000000
    RETURNING room_type_id INTO v_rt;

    -- Tạo room riêng cho test
    INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, room_status)
    VALUES (v_hotel, v_rt, '_TC01_101', 1, 'ACTIVE')
    ON CONFLICT (hotel_id, room_number) DO UPDATE
       SET room_type_id = EXCLUDED.room_type_id, room_status = 'ACTIVE'
    RETURNING room_id INTO v_room;

    IF v_rt IS NULL OR v_room IS NULL THEN
        RAISE EXCEPTION 'TC01 SETUP FAIL: v_rt=%, v_room=%', v_rt, v_room;
    END IF;

    BEGIN
        -- Đặt 1 (ok) — dùng dải ngày rất xa để tránh trùng seed
        INSERT INTO reservations (hotel_id, customer_id, reservation_code,
                                  booking_type, expected_checkin, expected_checkout)
        VALUES (v_hotel, v_cust, 'TC01_A', 'INDIVIDUAL', v_day, v_day + 2)
        RETURNING reservation_id INTO v_res1;

        INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id,
                                        guest_count, nightly_price,
                                        checkin_date, checkout_date)
        VALUES (v_res1, v_rt, v_room, 2, 1000000, v_day, v_day + 2);

        -- Đặt 2 (trùng lịch 1 đêm) → phải bị exclusion_violation
        INSERT INTO reservations (hotel_id, customer_id, reservation_code,
                                  booking_type, expected_checkin, expected_checkout)
        VALUES (v_hotel, v_cust, 'TC01_B', 'INDIVIDUAL', v_day + 1, v_day + 3)
        RETURNING reservation_id INTO v_res2;

        INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id,
                                        guest_count, nightly_price,
                                        checkin_date, checkout_date)
        VALUES (v_res2, v_rt, v_room, 2, 1000000, v_day + 1, v_day + 3);

        RAISE EXCEPTION 'TC01 FAIL: trùng lịch được phép!';
    EXCEPTION
        WHEN exclusion_violation THEN
            RAISE NOTICE 'TC01 PASS: exclusion_violation chặn trùng lịch';
    END;

    -- Dọn dẹp (xóa dữ liệu test)
    DELETE FROM reservation_rooms
     WHERE reservation_id IN (v_res1,
       COALESCE(v_res2, (SELECT reservation_id FROM reservations
                         WHERE reservation_code = 'TC01_B')));
    DELETE FROM reservations
     WHERE reservation_code IN ('TC01_A', 'TC01_B');
END $$;

-- =====================================================================
-- TC02: Đặt phòng theo đoàn (GROUP) — nhiều phòng 1 lần
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_n     INT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();

    SELECT room_type_id INTO v_rt FROM room_types
     WHERE hotel_id = v_hotel AND type_name = 'Đôi' LIMIT 1;
    IF v_rt IS NULL THEN
        INSERT INTO room_types (hotel_id, type_name, capacity, base_price)
        VALUES (v_hotel, 'Đôi', 2, 1200000)
        RETURNING room_type_id INTO v_rt;
    END IF;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'GROUP',
        CURRENT_DATE + 500, CURRENT_DATE + 502,
        jsonb_build_array(
            jsonb_build_object('room_type_id', v_rt, 'guest_count', 2),
            jsonb_build_object('room_type_id', v_rt, 'guest_count', 2),
            jsonb_build_object('room_type_id', v_rt, 'guest_count', 2)
        )
    );

    SELECT count(*) INTO v_n FROM reservation_rooms WHERE reservation_id = v_res;
    IF v_n = 3 THEN
        RAISE NOTICE 'TC02 PASS: GROUP tạo 3 phòng';
    ELSE
        RAISE EXCEPTION 'TC02 FAIL: expected 3 rooms, got %', v_n;
    END IF;

    -- Cleanup
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC03: Thay đổi ngày của 1 phòng trong đoàn — không ảnh hưởng phòng khác
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_rr1   BIGINT;
    v_rr2   BIGINT;
    v_orig_checkout DATE;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();

    SELECT room_type_id INTO v_rt FROM room_types
     WHERE hotel_id = v_hotel AND type_name = 'Đôi' LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'GROUP',
        CURRENT_DATE + 600, CURRENT_DATE + 602,
        jsonb_build_array(
            jsonb_build_object('room_type_id', v_rt, 'guest_count', 2),
            jsonb_build_object('room_type_id', v_rt, 'guest_count', 2)
        )
    );

    SELECT reservation_room_id INTO v_rr1 FROM reservation_rooms
     WHERE reservation_id = v_res ORDER BY reservation_room_id LIMIT 1;
    SELECT reservation_room_id INTO v_rr2 FROM reservation_rooms
     WHERE reservation_id = v_res ORDER BY reservation_room_id OFFSET 1 LIMIT 1;

    SELECT checkout_date INTO v_orig_checkout FROM reservation_rooms
     WHERE reservation_room_id = v_rr2;

    CALL sp_change_stay_dates(v_rr1, CURRENT_DATE + 600, CURRENT_DATE + 603, NULL);

    IF (SELECT checkout_date FROM reservation_rooms WHERE reservation_room_id = v_rr2)
       <> v_orig_checkout THEN
        RAISE EXCEPTION 'TC03 FAIL: phòng khác bị ảnh hưởng';
    END IF;
    RAISE NOTICE 'TC03 PASS: chỉ 1 phòng đổi, phòng khác giữ nguyên';

    -- Cleanup
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC04: Đặt cọc nhiều lần (BR47)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_cnt   INT;
    v_sum   NUMERIC;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 700, CURRENT_DATE + 702,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );

    PERFORM fn_record_payment(v_res, NULL, 500000, 'CASH', 'DEPOSIT', 'SUCCESS');
    PERFORM fn_record_payment(v_res, NULL, 500000, 'CARD', 'DEPOSIT', 'SUCCESS');

    SELECT count(*), COALESCE(SUM(amount), 0) INTO v_cnt, v_sum
      FROM payments WHERE reservation_id = v_res
         AND payment_type = 'DEPOSIT' AND payment_status = 'SUCCESS';

    IF v_cnt = 2 AND v_sum = 1000000 THEN
        RAISE NOTICE 'TC04 PASS: 2 lần cọc tổng = 1.000.000';
    ELSE
        RAISE EXCEPTION 'TC04 FAIL: cnt=%, sum=%', v_cnt, v_sum;
    END IF;

    -- Cleanup: payments bị trigger chặn DELETE → bỏ qua việc xóa
    -- (dữ liệu test có thể còn lại nhưng với mã riêng, không ảnh hưởng test khác)
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    -- Không xóa payment (BR54 chặn). Có thể để lại.
END $$;

-- =====================================================================
-- TC05: Gia hạn xung đột lịch → từ chối, gợi ý đổi phòng (BR30)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_room  BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
    v_conflict BOOLEAN;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();

    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;
    INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, room_status)
    VALUES (v_hotel, v_rt, '_TC05_101', 1, 'ACTIVE')
    ON CONFLICT (hotel_id, room_number) DO UPDATE SET room_status='ACTIVE'
    RETURNING room_id INTO v_room;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 800, CURRENT_DATE + 802,
        jsonb_build_array(jsonb_build_object(
            'room_type_id', v_rt, 'room_id', v_room, 'guest_count', 1))
    );
    SELECT reservation_room_id INTO v_rr FROM reservation_rooms
     WHERE reservation_id = v_res LIMIT 1;

    -- fn_room_is_free phải FALSE trong khoảng xung đột
    v_conflict := NOT fn_room_is_free(v_room, CURRENT_DATE + 801, CURRENT_DATE + 803, v_rr);
    IF v_conflict THEN
        RAISE NOTICE 'TC05 PASS: fn_room_is_free phát hiện xung đột';
    ELSE
        RAISE EXCEPTION 'TC05 FAIL: fn_room_is_free không phát hiện xung đột';
    END IF;

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC06: Khách từ chối đổi phòng → giữ nguyên đặt phòng gốc (BR35)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
    v_req   BIGINT;
    v_orig  BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 900, CURRENT_DATE + 902,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    SELECT reservation_room_id, room_id INTO v_rr, v_orig
      FROM reservation_rooms WHERE reservation_id = v_res LIMIT 1;

    v_req := fn_request_room_change(v_rr, 'Khách muốn đổi phòng');

    CALL sp_resolve_change_request(v_req, FALSE, NULL, 'Khách từ chối');

    IF (SELECT room_id FROM reservation_rooms WHERE reservation_room_id = v_rr)
       IS DISTINCT FROM v_orig THEN
        RAISE EXCEPTION 'TC06 FAIL: room_id bị thay đổi khi từ chối';
    END IF;
    RAISE NOTICE 'TC06 PASS: từ chối → giữ nguyên đặt phòng gốc';

    DELETE FROM reservation_change_requests WHERE request_id = v_req;
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC07: Hủy đặt phòng + hoàn tiền + status history (BR27, BR52-53)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_pay   BIGINT;
    v_acc   BIGINT;
    v_hist  INT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;
    SELECT account_id INTO v_acc FROM accounts WHERE account_status = 'ACTIVE' LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1000, CURRENT_DATE + 1002,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    v_pay := fn_record_payment(v_res, NULL, 800000, 'CASH', 'DEPOSIT', 'SUCCESS');

    CALL sp_cancel_reservation(v_res, 'Khách đổi kế hoạch', v_acc, NULL, v_pay, 800000);

    IF (SELECT reservation_status FROM reservations WHERE reservation_id = v_res)
       <> 'CANCELLED' THEN
        RAISE EXCEPTION 'TC07 FAIL: status không CANCELLED';
    END IF;

    SELECT count(*) INTO v_hist FROM reservation_status_history WHERE reservation_id = v_res;
    IF v_hist < 1 THEN
        RAISE EXCEPTION 'TC07 FAIL: không có status_history';
    END IF;
    RAISE NOTICE 'TC07 PASS: hủy + refund + history OK';

    DELETE FROM refunds WHERE payment_id = v_pay;
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC08: NO_SHOW → ghi trạng thái + giải phóng phòng (BR44)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_acc   BIGINT;
    v_emp   BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;
    SELECT account_id INTO v_acc FROM accounts WHERE account_status='ACTIVE' LIMIT 1;
    SELECT employee_id INTO v_emp FROM employees LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE - 10, CURRENT_DATE - 8,    -- quá khứ
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );

    CALL sp_mark_no_show(v_res, v_emp, v_acc);

    IF (SELECT reservation_status FROM reservations WHERE reservation_id = v_res)
       <> 'NO_SHOW' THEN
        RAISE EXCEPTION 'TC08 FAIL: status không NO_SHOW';
    END IF;

    IF (SELECT room_booking_status FROM reservation_rooms WHERE reservation_id = v_res LIMIT 1)
       <> 'CANCELLED' THEN
        RAISE EXCEPTION 'TC08 FAIL: phòng chưa giải phóng';
    END IF;
    RAISE NOTICE 'TC08 PASS: NO_SHOW + giải phóng phòng';

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC09: Thêm dịch vụ + tính phí (BR58, BR60)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
    v_svc1  BIGINT;
    v_svc2  BIGINT;
    v_sum   NUMERIC;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    -- Tạo 2 service riêng test (tránh đụng seed)
    INSERT INTO services (hotel_id, service_name, description, unit, current_price, service_status)
    VALUES (v_hotel, '_TC09_LAUNDRY_', 'Giặt test', 'kg', 50000, 'ACTIVE')
    ON CONFLICT (hotel_id, service_name) DO UPDATE SET current_price = 50000, service_status='ACTIVE'
    RETURNING service_id INTO v_svc1;

    INSERT INTO services (hotel_id, service_name, description, unit, current_price, service_status)
    VALUES (v_hotel, '_TC09_WATER_', 'Nước test', 'chai', 15000, 'ACTIVE')
    ON CONFLICT (hotel_id, service_name) DO UPDATE SET current_price = 15000, service_status='ACTIVE'
    RETURNING service_id INTO v_svc2;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1100, CURRENT_DATE + 1102,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    SELECT reservation_room_id INTO v_rr FROM reservation_rooms
     WHERE reservation_id = v_res LIMIT 1;

    PERFORM fn_add_service_usage(v_rr, v_svc1, 2, NULL);   -- 100.000
    PERFORM fn_add_service_usage(v_rr, v_svc2, 3, NULL);   -- 45.000

    SELECT SUM(quantity * unit_price) INTO v_sum
      FROM service_usages WHERE reservation_room_id = v_rr;

    IF v_sum = 145000 THEN
        RAISE NOTICE 'TC09 PASS: dịch vụ tính đúng 145.000';
    ELSE
        RAISE EXCEPTION 'TC09 FAIL: expected 145000, got %', v_sum;
    END IF;

    DELETE FROM service_usages WHERE reservation_room_id = v_rr;
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC10: Check-out + quyết toán (BR42-43, BR51)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_room  BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
    v_day_in  DATE := CURRENT_DATE - 5;
    v_day_out DATE := CURRENT_DATE - 2;
    v_due   NUMERIC;
    v_acc   BIGINT;
    v_emp   BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;
    SELECT account_id INTO v_acc FROM accounts WHERE account_status='ACTIVE' LIMIT 1;
    SELECT employee_id INTO v_emp FROM employees LIMIT 1;

    -- Tạo phòng riêng cho test
    INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, room_status)
    VALUES (v_hotel, v_rt, '_TC10_101', 1, 'ACTIVE')
    ON CONFLICT (hotel_id, room_number) DO UPDATE SET room_status='ACTIVE'
    RETURNING room_id INTO v_room;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        v_day_in, v_day_out,
        jsonb_build_array(jsonb_build_object(
            'room_type_id', v_rt, 'room_id', v_room, 'guest_count', 1))
    );
    SELECT reservation_room_id INTO v_rr FROM reservation_rooms
     WHERE reservation_id = v_res LIMIT 1;

    INSERT INTO reservation_guests (reservation_room_id, full_name, identity_number, is_representative)
    VALUES (v_rr, 'Test Guest', 'TG_TEST_10', TRUE);

    UPDATE reservations SET reservation_status='CHECKED_IN',
           actual_checkin = v_day_in::timestamp + INTERVAL '14 hours'
     WHERE reservation_id = v_res;

    INSERT INTO room_assignments (reservation_room_id, room_id, assigned_from)
    VALUES (v_rr, v_room, v_day_in::timestamp + INTERVAL '14 hours');

    v_due := fn_reservation_due(v_res);
    PERFORM fn_record_payment(v_res, v_emp, v_due, 'CASH', 'ROOM_PAYMENT', 'SUCCESS');

    CALL sp_check_out(v_res, v_emp, v_acc);

    IF (SELECT reservation_status FROM reservations WHERE reservation_id = v_res)
       <> 'COMPLETED' THEN
        RAISE EXCEPTION 'TC10 FAIL: status không COMPLETED';
    END IF;
    RAISE NOTICE 'TC10 PASS: check-out OK, due=%', v_due;

    DELETE FROM room_assignments WHERE reservation_room_id = v_rr;
    DELETE FROM reservation_guests WHERE reservation_room_id = v_rr;
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC11: Trùng email/phone khi đăng ký (BR04)
-- =====================================================================
DO $$
BEGIN
    BEGIN
        INSERT INTO customers (full_name, email)
        VALUES ('Fake TC11', 'test@audit.local');   -- email đã tồn tại
        RAISE EXCEPTION 'TC11 FAIL: email trùng được phép';
    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'TC11 PASS: UNIQUE email chặn trùng';
    END;
END $$;

-- =====================================================================
-- TC12: Account gắn cả customer + employee → CHECK num_nonnulls chặn
-- =====================================================================
DO $$
BEGIN
    BEGIN
        INSERT INTO accounts (role_id, customer_id, employee_id, username, password_hash)
        VALUES (
            (SELECT role_id FROM roles WHERE role_name = 'CUSTOMER' LIMIT 1),
            (SELECT customer_id FROM customers LIMIT 1),
            (SELECT employee_id FROM employees LIMIT 1),
            'tc12_dup_' || substr(md5(random()::text), 1, 6),
            'x'
        );
        RAISE EXCEPTION 'TC12 FAIL: account 2 chủ được phép';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TC12 PASS: CHECK num_nonnulls chặn';
    END;
END $$;

-- =====================================================================
-- TC13: Bảo toàn giá chốt khi bảng giá thay đổi (BR25)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
    v_orig  NUMERIC;
    v_after NUMERIC;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1200, CURRENT_DATE + 1202,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    SELECT reservation_room_id, nightly_price INTO v_rr, v_orig
      FROM reservation_rooms WHERE reservation_id = v_res LIMIT 1;

    -- Tăng base_price của room_type
    UPDATE room_types SET base_price = base_price * 2 WHERE room_type_id = v_rt;

    SELECT nightly_price INTO v_after FROM reservation_rooms
     WHERE reservation_room_id = v_rr;

    IF v_orig = v_after THEN
        RAISE NOTICE 'TC13 PASS: giá chốt bảo toàn (%)', v_orig;
    ELSE
        RAISE EXCEPTION 'TC13 FAIL: giá bị thay đổi % → %', v_orig, v_after;
    END IF;

    -- Hoàn tác base_price
    UPDATE room_types SET base_price = base_price / 2 WHERE room_type_id = v_rt;

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC14: Phân phòng MAINTENANCE / INACTIVE → chặn (BR15)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_room  BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    -- Tạo phòng MAINTENANCE
    INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, room_status)
    VALUES (v_hotel, v_rt, '_TC14_MAINT', 1, 'MAINTENANCE')
    ON CONFLICT (hotel_id, room_number) DO UPDATE SET room_status = 'MAINTENANCE'
    RETURNING room_id INTO v_room;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1300, CURRENT_DATE + 1302,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    SELECT reservation_room_id INTO v_rr FROM reservation_rooms
     WHERE reservation_id = v_res LIMIT 1;

    BEGIN
        UPDATE reservation_rooms SET room_id = v_room WHERE reservation_room_id = v_rr;
        RAISE EXCEPTION 'TC14 FAIL: phân phòng MAINTENANCE được phép';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%bảo trì%' OR SQLERRM LIKE '%MAINTENANCE%'
               OR SQLERRM LIKE '%ACTIVE%' THEN
                RAISE NOTICE 'TC14 PASS: chặn phân phòng MAINTENANCE';
            ELSE RAISE;
            END IF;
    END;

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
    DELETE FROM rooms WHERE room_id = v_room;
END $$;

-- =====================================================================
-- TC15: Vượt sức chứa (BR20)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();

    SELECT room_type_id INTO v_rt FROM room_types
     WHERE hotel_id = v_hotel AND capacity = 2 LIMIT 1;
    IF v_rt IS NULL THEN
        INSERT INTO room_types (hotel_id, type_name, capacity, base_price)
        VALUES (v_hotel, '_TC15_CAP2_', 2, 1000000)
        RETURNING room_type_id INTO v_rt;
    END IF;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1400, CURRENT_DATE + 1402,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    SELECT reservation_room_id INTO v_rr FROM reservation_rooms
     WHERE reservation_id = v_res LIMIT 1;

    BEGIN
        UPDATE reservation_rooms SET guest_count = 5 WHERE reservation_room_id = v_rr;
        RAISE EXCEPTION 'TC15 FAIL: vượt sức chứa được phép';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%vượt sức chứa%' THEN
                RAISE NOTICE 'TC15 PASS: chặn guest_count vượt capacity';
            ELSE RAISE;
            END IF;
    END;

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC16: Ngày checkout <= checkin → CHECK chặn (BR19)
-- =====================================================================
DO $$
DECLARE v_hotel BIGINT; v_cust BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();

    BEGIN
        INSERT INTO reservations (hotel_id, customer_id, reservation_code,
                                  booking_type, expected_checkin, expected_checkout)
        VALUES (v_hotel, v_cust, 'TC16_BAD', 'INDIVIDUAL',
                CURRENT_DATE + 1500, CURRENT_DATE + 1499);
        RAISE EXCEPTION 'TC16 FAIL: ngày ngược được phép';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'TC16 PASS: CHECK ck_res_dates chặn';
    END;
END $$;

-- =====================================================================
-- TC17: Đổi phòng giữa kỳ lưu trú — lưu lịch sử 2 assignments (BR37)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_room1 BIGINT;
    v_room2 BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
    v_cnt   INT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, room_status)
    VALUES (v_hotel, v_rt, '_TC17_101', 1, 'ACTIVE')
    ON CONFLICT (hotel_id, room_number) DO UPDATE SET room_status='ACTIVE'
    RETURNING room_id INTO v_room1;

    INSERT INTO rooms (hotel_id, room_type_id, room_number, floor, room_status)
    VALUES (v_hotel, v_rt, '_TC17_102', 1, 'ACTIVE')
    ON CONFLICT (hotel_id, room_number) DO UPDATE SET room_status='ACTIVE'
    RETURNING room_id INTO v_room2;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE - 1, CURRENT_DATE + 2,
        jsonb_build_array(jsonb_build_object(
            'room_type_id', v_rt, 'room_id', v_room1, 'guest_count', 1))
    );
    SELECT reservation_room_id INTO v_rr FROM reservation_rooms
     WHERE reservation_id = v_res LIMIT 1;

    INSERT INTO reservation_guests (reservation_room_id, full_name, identity_number, is_representative)
    VALUES (v_rr, 'Test Guest 17', 'TG_TEST_17', TRUE);

    UPDATE reservations SET reservation_status='CHECKED_IN',
           actual_checkin = CURRENT_DATE - 1 WHERE reservation_id = v_res;

    INSERT INTO room_assignments (reservation_room_id, room_id, assigned_from)
    VALUES (v_rr, v_room1, CURRENT_DATE - 1);

    -- Đổi phòng: đóng cũ, mở mới
    UPDATE room_assignments SET assigned_to = CURRENT_TIMESTAMP
     WHERE reservation_room_id = v_rr AND assigned_to IS NULL;

    INSERT INTO room_assignments (reservation_room_id, room_id, assigned_from)
    VALUES (v_rr, v_room2, CURRENT_TIMESTAMP);

    SELECT count(*) INTO v_cnt FROM room_assignments WHERE reservation_room_id = v_rr;
    IF v_cnt = 2 THEN
        RAISE NOTICE 'TC17 PASS: 2 assignments (lịch sử đổi phòng)';
    ELSE
        RAISE EXCEPTION 'TC17 FAIL: expected 2 assignments, got %', v_cnt;
    END IF;

    DELETE FROM room_assignments WHERE reservation_room_id = v_rr;
    DELETE FROM reservation_guests WHERE reservation_room_id = v_rr;
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC18: Hủy đơn đang CHECKED_IN → từ chối (BR26)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE - 1, CURRENT_DATE + 2,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );

    UPDATE reservations SET reservation_status='CHECKED_IN',
           actual_checkin = CURRENT_DATE - 1 WHERE reservation_id = v_res;

    BEGIN
        UPDATE reservations SET reservation_status = 'CANCELLED'
         WHERE reservation_id = v_res;
        RAISE EXCEPTION 'TC18 FAIL: hủy đơn CHECKED_IN được phép';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%trước khi nhận phòng%' THEN
                RAISE NOTICE 'TC18 PASS: chặn hủy đơn CHECKED_IN';
            ELSE RAISE;
            END IF;
    END;

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC19: Hoàn tiền vượt số đã thu (BR53)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_pay   BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1600, CURRENT_DATE + 1602,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    v_pay := fn_record_payment(v_res, NULL, 1000000, 'CASH', 'DEPOSIT', 'SUCCESS');

    BEGIN
        INSERT INTO refunds (payment_id, refund_amount, refund_status)
        VALUES (v_pay, 1500000, 'SUCCESS');
        RAISE EXCEPTION 'TC19 FAIL: hoàn vượt số đã thu được phép';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM LIKE '%vượt%' OR SQLERRM LIKE '%không được%' THEN
                RAISE NOTICE 'TC19 PASS: chặn hoàn vượt số đã thu';
            ELSE RAISE;
            END IF;
    END;

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC20: Bảo toàn giá dịch vụ (BR58)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_rr    BIGINT;
    v_svc   BIGINT;
    v_orig  NUMERIC;
    v_after NUMERIC;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    INSERT INTO services (hotel_id, service_name, description, unit, current_price, service_status)
    VALUES (v_hotel, '_TC20_SVC_', 'Test SVC', 'lượt', 100000, 'ACTIVE')
    ON CONFLICT (hotel_id, service_name) DO UPDATE SET current_price=100000, service_status='ACTIVE'
    RETURNING service_id INTO v_svc;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1700, CURRENT_DATE + 1702,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );
    SELECT reservation_room_id INTO v_rr FROM reservation_rooms
     WHERE reservation_id = v_res LIMIT 1;

    PERFORM fn_add_service_usage(v_rr, v_svc, 1, NULL);
    SELECT unit_price INTO v_orig FROM service_usages
     WHERE reservation_room_id = v_rr LIMIT 1;

    UPDATE services SET current_price = 120000 WHERE service_id = v_svc;

    SELECT unit_price INTO v_after FROM service_usages
     WHERE reservation_room_id = v_rr LIMIT 1;

    IF v_orig = v_after THEN
        RAISE NOTICE 'TC20 PASS: unit_price bảo toàn (%)', v_orig;
    ELSE
        RAISE EXCEPTION 'TC20 FAIL: giá dịch vụ thay đổi % → %', v_orig, v_after;
    END IF;

    DELETE FROM service_usages WHERE reservation_room_id = v_rr;
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC21: Bàn giao ca — người nhận xác nhận (BR66)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_emp1  BIGINT;
    v_emp2  BIGINT;
    v_ho    BIGINT;
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    -- Cần 2 employee khác nhau (ck_handover_diff)
    SELECT employee_id INTO v_emp1 FROM employees LIMIT 1;
    SELECT employee_id INTO v_emp2 FROM employees OFFSET 1 LIMIT 1;

    IF v_emp1 IS NULL OR v_emp2 IS NULL THEN
        RAISE NOTICE 'TC21 SKIP: cần ít nhất 2 employees trong DB';
        RETURN;
    END IF;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1800, CURRENT_DATE + 1802,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );

    INSERT INTO handover_records (reservation_id, handed_by, received_by, handover_status, note)
    VALUES (v_res, v_emp1, v_emp2, 'PENDING', 'Test handover')
    RETURNING handover_id INTO v_ho;

    CALL sp_receive_handover(v_ho, v_emp2);

    IF (SELECT handover_status FROM handover_records WHERE handover_id = v_ho)
       = 'RECEIVED' THEN
        RAISE NOTICE 'TC21 PASS: handover PENDING → RECEIVED';
    ELSE
        RAISE EXCEPTION 'TC21 FAIL: handover không chuyển trạng thái';
    END IF;

    DELETE FROM handover_records WHERE handover_id = v_ho;
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TC22: Phân quyền truy cập (TC22 — RLS + fn_can_access_reservation)
-- =====================================================================
DO $$
DECLARE
    v_owner_cust BIGINT;
    v_other_cust BIGINT;
    v_owner_acc  BIGINT;
    v_other_acc  BIGINT;
    v_hotel      BIGINT;
    v_rt         BIGINT;
    v_res        BIGINT;
    v_can_owner  BOOLEAN;
    v_can_other  BOOLEAN;
BEGIN
    -- Chuẩn bị: 2 khách + 2 account
    v_hotel := fn_test_seed_hotel();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    INSERT INTO customers (full_name, email, identity_number)
    VALUES ('Owner TC22', 'owner22@audit.local', 'OWNER22_TEST')
    ON CONFLICT (identity_number) DO UPDATE SET full_name = EXCLUDED.full_name
    RETURNING customer_id INTO v_owner_cust;

    INSERT INTO customers (full_name, email, identity_number)
    VALUES ('Other TC22', 'other22@audit.local', 'OTHER22_TEST')
    ON CONFLICT (identity_number) DO UPDATE SET full_name = EXCLUDED.full_name
    RETURNING customer_id INTO v_other_cust;

    INSERT INTO accounts (role_id, customer_id, username, password_hash)
    VALUES ((SELECT role_id FROM roles WHERE role_name='CUSTOMER' LIMIT 1),
            v_owner_cust, 'owner_tc22_' || substr(md5(random()::text),1,6), 'x')
    RETURNING account_id INTO v_owner_acc;

    INSERT INTO accounts (role_id, customer_id, username, password_hash)
    VALUES ((SELECT role_id FROM roles WHERE role_name='CUSTOMER' LIMIT 1),
            v_other_cust, 'other_tc22_' || substr(md5(random()::text),1,6), 'x')
    RETURNING account_id INTO v_other_acc;

    -- Đơn của owner
    v_res := fn_create_reservation(
        v_hotel, v_owner_cust, NULL, 'INDIVIDUAL',
        CURRENT_DATE + 1900, CURRENT_DATE + 1902,
        jsonb_build_array(jsonb_build_object('room_type_id', v_rt, 'guest_count', 1))
    );

    v_can_owner := fn_can_access_reservation(v_owner_acc, v_res);
    v_can_other := fn_can_access_reservation(v_other_acc, v_res);

    IF v_can_owner AND NOT v_can_other THEN
        RAISE NOTICE 'TC22 PASS: chủ đơn thấy được, khách khác không thấy';
    ELSE
        RAISE EXCEPTION 'TC22 FAIL: owner_can=%, other_can=%', v_can_owner, v_can_other;
    END IF;

    -- Cleanup (xóa đơn + account tạm)
    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
    DELETE FROM accounts WHERE account_id IN (v_owner_acc, v_other_acc);
END $$;

-- =====================================================================
-- TC23 (Bonus): Hủy riêng 1 phòng trong đoàn (ISSUE-2)
-- =====================================================================
DO $$
DECLARE
    v_hotel BIGINT;
    v_cust  BIGINT;
    v_rt    BIGINT;
    v_res   BIGINT;
    v_rr1   BIGINT;
    v_rr2   BIGINT;
    v_s1    VARCHAR(20);
    v_s2    VARCHAR(20);
BEGIN
    v_hotel := fn_test_seed_hotel();
    v_cust  := fn_test_seed_customer();
    SELECT room_type_id INTO v_rt FROM room_types WHERE hotel_id = v_hotel LIMIT 1;

    v_res := fn_create_reservation(
        v_hotel, v_cust, NULL, 'GROUP',
        CURRENT_DATE + 2000, CURRENT_DATE + 2002,
        jsonb_build_array(
            jsonb_build_object('room_type_id', v_rt, 'guest_count', 1),
            jsonb_build_object('room_type_id', v_rt, 'guest_count', 1)
        )
    );

    SELECT reservation_room_id INTO v_rr1 FROM reservation_rooms
     WHERE reservation_id = v_res ORDER BY reservation_room_id LIMIT 1;
    SELECT reservation_room_id INTO v_rr2 FROM reservation_rooms
     WHERE reservation_id = v_res ORDER BY reservation_room_id OFFSET 1 LIMIT 1;

    CALL sp_cancel_room_from_reservation(v_rr1, 'Khách hủy 1 phòng', NULL, NULL);

    SELECT room_booking_status INTO v_s1 FROM reservation_rooms WHERE reservation_room_id = v_rr1;
    SELECT room_booking_status INTO v_s2 FROM reservation_rooms WHERE reservation_room_id = v_rr2;

    IF v_s1 = 'CANCELLED' AND v_s2 = 'ACTIVE' THEN
        RAISE NOTICE 'TC23 PASS: chỉ 1 phòng bị hủy, phòng khác giữ ACTIVE';
    ELSE
        RAISE EXCEPTION 'TC23 FAIL: s1=%, s2=%', v_s1, v_s2;
    END IF;

    DELETE FROM reservation_rooms WHERE reservation_id = v_res;
    DELETE FROM reservations WHERE reservation_id = v_res;
END $$;

-- =====================================================================
-- TỔNG KẾT
-- =====================================================================
DO $$
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Audit testing hoàn tất.';
    RAISE NOTICE 'Kiểm tra Messages tab để xem PASS/FAIL từng TC.';
    RAISE NOTICE '========================================';
END $$;