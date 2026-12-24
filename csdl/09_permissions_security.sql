-- =====================================================================
-- 09_permissions_security.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. TẠO ROLE ỨNG DỤNG (chạy với quyền superuser)
-- ---------------------------------------------------------------------
-- ⚠️ Đổi password trước khi deploy production
DROP ROLE IF EXISTS app_admin, app_manager, app_receptionist, app_customer;

CREATE ROLE app_admin      LOGIN PASSWORD 'ChangeMe_Admin_2026';
CREATE ROLE app_manager    LOGIN PASSWORD 'ChangeMe_Manager_2026';
CREATE ROLE app_receptionist LOGIN PASSWORD 'ChangeMe_Receptionist_2026';
CREATE ROLE app_customer   LOGIN PASSWORD 'ChangeMe_Customer_2026';

-- ---------------------------------------------------------------------
-- 2. QUYỀN CƠ BẢN (schema usage, sequences)
-- ---------------------------------------------------------------------
GRANT USAGE ON SCHEMA public
   TO app_admin, app_manager, app_receptionist, app_customer;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public
   TO app_admin, app_manager, app_receptionist, app_customer;

-- ---------------------------------------------------------------------
-- 3. ADMIN — toàn quyền
-- ---------------------------------------------------------------------
GRANT ALL ON ALL TABLES    IN SCHEMA public TO app_admin;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO app_admin;
GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA public TO app_admin;

-- ---------------------------------------------------------------------
-- 4. MANAGER — quản lý danh mục + báo cáo, không xóa audit
-- ---------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE ON
    hotels, room_types, rooms, rate_plans, services
    TO app_manager;

GRANT SELECT ON
    customers, employees, accounts, roles,
    reservations, reservation_rooms, reservation_guests,
    room_assignments, reservation_contacts,
    reservation_change_requests, reservation_status_history,
    payments, refunds, service_usages, incident_reports,
    handover_records, activity_logs, backup_records
    TO app_manager;

GRANT EXECUTE ON FUNCTION
    fn_room_price, fn_room_is_free, fn_available_rooms, fn_suggest_rooms,
    fn_reservation_due, fn_revenue_report, fn_occupancy_report
    TO app_manager;

GRANT EXECUTE ON PROCEDURE
    sp_extend_stay
    -- (nếu có procedures khác cho manager, thêm ở đây)
    TO app_manager;

GRANT SELECT ON
    v_reservation_bill, v_daily_revenue, v_reservation_details
    TO app_manager;

-- ---------------------------------------------------------------------
-- 5. RECEPTIONIST — vận hành đặt phòng/check-in/check-out/thanh toán
-- ---------------------------------------------------------------------
GRANT SELECT ON
    hotels, room_types, rooms, rate_plans, services,
    customers, employees, roles,
    reservations, reservation_rooms, reservation_guests,
    room_assignments, reservation_contacts,
    reservation_change_requests, reservation_status_history,
    payments, refunds, service_usages, incident_reports,
    handover_records, activity_logs
    TO app_receptionist;

GRANT INSERT, UPDATE ON
    reservations, reservation_rooms, reservation_guests,
    room_assignments, reservation_contacts,
    reservation_change_requests, payments, refunds,
    service_usages, incident_reports, handover_records
    TO app_receptionist;

GRANT UPDATE ON rooms TO app_receptionist;
GRANT SELECT ON v_reservation_bill, v_reservation_details TO app_receptionist;

GRANT EXECUTE ON FUNCTION
    fn_room_price, fn_room_is_free, fn_available_rooms, fn_suggest_rooms,
    fn_reservation_due, fn_add_reservation_guest, fn_record_payment,
    fn_add_service_usage, fn_request_extension, fn_request_room_change
    TO app_receptionist;

GRANT EXECUTE ON PROCEDURE
    sp_confirm_reservation, sp_cancel_reservation,
    sp_cancel_room_from_reservation,
    sp_assign_room, sp_check_in, sp_check_out,
    sp_mark_no_show, sp_change_stay_dates,
    sp_propose_room_change, sp_resolve_change_request,
    sp_receive_handover
    TO app_receptionist;

-- ---------------------------------------------------------------------
-- 6. CUSTOMER — chỉ thao tác dữ liệu của chính mình (RLS bật sau)
-- ---------------------------------------------------------------------
GRANT SELECT ON
    hotels, room_types, rooms, rate_plans, services, roles
    TO app_customer;

GRANT SELECT, INSERT, UPDATE ON
    reservations, reservation_rooms, reservation_guests,
    payments, reservation_change_requests, service_usages
    TO app_customer;

GRANT EXECUTE ON FUNCTION
    fn_available_rooms, fn_room_price,
    fn_can_access_reservation, fn_my_reservations,
    fn_reservation_due
    TO app_customer;

GRANT EXECUTE ON PROCEDURE
    sp_cancel_reservation
    TO app_customer;

-- ---------------------------------------------------------------------
-- 7. ROW-LEVEL SECURITY cho CUSTOMER (TC22)
-- ---------------------------------------------------------------------
-- Nguyên tắc: customer chỉ thấy dữ liệu của chính mình
-- Sử dụng `current_setting('app.account_id')` do Java set trước khi query
ALTER TABLE reservations                ENABLE ROW LEVEL SECURITY;
ALTER TABLE reservation_rooms           ENABLE ROW LEVEL SECURITY;
ALTER TABLE reservation_guests          ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE refunds                     ENABLE ROW LEVEL SECURITY;
ALTER TABLE reservation_change_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE service_usages              ENABLE ROW LEVEL SECURITY;

-- Helper: lấy customer_id của account đang login
CREATE OR REPLACE FUNCTION fn_current_customer_id() RETURNS BIGINT AS $$
    SELECT c.customer_id
      FROM accounts a
      JOIN customers c ON c.customer_id = a.customer_id
     WHERE a.account_id = fn_ctx_int('app.account_id')
       AND a.account_status = 'ACTIVE';
$$ LANGUAGE sql STABLE;

-- Policy cho reservations: chỉ thấy đơn của mình
DROP POLICY IF EXISTS p_customer_reservations ON reservations;
CREATE POLICY p_customer_reservations ON reservations
    FOR ALL TO app_customer
    USING (customer_id = fn_current_customer_id());

-- Policy cho reservation_rooms: chỉ thấy phòng thuộc đơn của mình
DROP POLICY IF EXISTS p_customer_reservation_rooms ON reservation_rooms;
CREATE POLICY p_customer_reservation_rooms ON reservation_rooms
    FOR ALL TO app_customer
    USING (reservation_id IN (
        SELECT reservation_id FROM reservations
         WHERE customer_id = fn_current_customer_id()
    ));

-- Policy cho reservation_guests
DROP POLICY IF EXISTS p_customer_reservation_guests ON reservation_guests;
CREATE POLICY p_customer_reservation_guests ON reservation_guests
    FOR ALL TO app_customer
    USING (reservation_room_id IN (
        SELECT rr.reservation_room_id
          FROM reservation_rooms rr
          JOIN reservations r USING (reservation_id)
         WHERE r.customer_id = fn_current_customer_id()
    ));

-- Policy cho payments
DROP POLICY IF EXISTS p_customer_payments ON payments;
CREATE POLICY p_customer_payments ON payments
    FOR ALL TO app_customer
    USING (reservation_id IN (
        SELECT reservation_id FROM reservations
         WHERE customer_id = fn_current_customer_id()
    ));

-- Policy cho refunds
DROP POLICY IF EXISTS p_customer_refunds ON refunds;
CREATE POLICY p_customer_refunds ON refunds
    FOR ALL TO app_customer
    USING (payment_id IN (
        SELECT p.payment_id FROM payments p
          JOIN reservations r USING (reservation_id)
         WHERE r.customer_id = fn_current_customer_id()
    ));

-- Policy cho reservation_change_requests
DROP POLICY IF EXISTS p_customer_change_requests ON reservation_change_requests;
CREATE POLICY p_customer_change_requests ON reservation_change_requests
    FOR ALL TO app_customer
    USING (reservation_room_id IN (
        SELECT rr.reservation_room_id
          FROM reservation_rooms rr
          JOIN reservations r USING (reservation_id)
         WHERE r.customer_id = fn_current_customer_id()
    ));

-- Policy cho service_usages
DROP POLICY IF EXISTS p_customer_service_usages ON service_usages;
CREATE POLICY p_customer_service_usages ON service_usages
    FOR ALL TO app_customer
    USING (reservation_room_id IN (
        SELECT rr.reservation_room_id
          FROM reservation_rooms rr
          JOIN reservations r USING (reservation_id)
         WHERE r.customer_id = fn_current_customer_id()
    ));

-- ---------------------------------------------------------------------
-- 8. SIẾT CHẶT QUYỀN NGUY HIỂM
-- ---------------------------------------------------------------------
-- Không ai được xóa vĩnh viễn các bảng tài chính / audit (BR54)
REVOKE DELETE ON
    activity_logs, reservation_status_history,
    payments, refunds
    FROM app_manager, app_receptionist, app_customer;

-- Không được TRUNCATE
REVOKE TRUNCATE ON ALL TABLES IN SCHEMA public
    FROM app_manager, app_receptionist, app_customer;

-- Không được sửa audit logs
REVOKE UPDATE ON activity_logs, reservation_status_history
    FROM app_manager, app_receptionist, app_customer;

-- Customer không được đọc accounts/roles của người khác
-- (accounts không grant cho customer - mặc định đã deny)

-- ---------------------------------------------------------------------
-- 9. KIỂM TRA BẢO MẬT (manual test)
-- ---------------------------------------------------------------------
-- Chạy trong session của app_customer:
--
--   -- Set account context (giả sử account_id=1 là customer An)
--   SET LOCAL app.account_id = '1';
--
--   -- Test 1: Chỉ thấy đơn của An
--   SELECT * FROM reservations;
--   -- → chỉ trả về các đơn có customer_id = customer_id của An
--
--   -- Test 2: Không thấy đơn của khách khác
--   SELECT * FROM reservations
--    WHERE reservation_id = (
--        SELECT reservation_id FROM reservations LIMIT 1 OFFSET 1
--    );
--   -- → 0 rows nếu đơn đó thuộc khách khác
--
--   -- Test 3: Không thể hủy đơn của khách khác
--   CALL sp_cancel_reservation(<id_của_khách_khác>, 'hack', 1);
--   -- → RAISE: 'Không có quyền thao tác ... (403)'
--
--   -- Test 4: Reset về superuser để chạy tiếp
--   RESET app.account_id;