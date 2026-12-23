-- =====================================================================
-- 07_views_reports.sql
-- Views & functions báo cáo (BR50, BR60, BR65, UC-17, UC-18)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. HÓA ĐƠN TỔNG HỢP — [FIX-BUG-2]
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_reservation_bill AS
SELECT
    r.reservation_id,
    r.reservation_code,
    r.hotel_id,
    COALESCE(rm.room_total,    0) AS room_total,
    COALESCE(sv.service_total, 0) AS service_total,
    COALESCE(rm.room_total, 0) + COALESCE(sv.service_total, 0) AS grand_total,
    COALESCE(pd.paid,     0) AS paid_amount,
    COALESCE(rf.refunded, 0) AS refunded_amount,
    COALESCE(rm.room_total, 0) + COALESCE(sv.service_total, 0)
        - COALESCE(pd.paid, 0) + COALESCE(rf.refunded, 0) AS balance_due
FROM reservations r
LEFT JOIN (
    SELECT reservation_id,
           SUM(nightly_price * (checkout_date - checkin_date)) AS room_total
      FROM reservation_rooms
     WHERE room_booking_status <> 'CANCELLED'
     GROUP BY reservation_id
) rm USING (reservation_id)
LEFT JOIN (
    SELECT rr.reservation_id,
           SUM(su.quantity * su.unit_price) AS service_total
      FROM service_usages su
      JOIN reservation_rooms rr USING (reservation_room_id)
     WHERE rr.room_booking_status <> 'CANCELLED'          -- [FIX-BUG-2]
     GROUP BY rr.reservation_id
) sv USING (reservation_id)
LEFT JOIN (
    SELECT reservation_id, SUM(amount) AS paid
      FROM payments
     WHERE payment_status = 'SUCCESS'
     GROUP BY reservation_id
) pd USING (reservation_id)
LEFT JOIN (
    SELECT p.reservation_id, SUM(f.refund_amount) AS refunded
      FROM refunds f JOIN payments p USING (payment_id)
     WHERE f.refund_status = 'SUCCESS'
     GROUP BY p.reservation_id
) rf USING (reservation_id);

-- ---------------------------------------------------------------------
-- 2. DOANH THU THEO NGÀY (BR50)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_daily_revenue AS
SELECT
    r.hotel_id,
    p.payment_time::date AS revenue_date,
    SUM(p.amount) AS total_paid,
    COALESCE(SUM(f.refunded), 0) AS total_refunded,
    SUM(p.amount) - COALESCE(SUM(f.refunded), 0) AS net_revenue
FROM payments p
JOIN reservations r USING (reservation_id)
LEFT JOIN (
    SELECT payment_id, SUM(refund_amount) AS refunded
      FROM refunds
     WHERE refund_status = 'SUCCESS'
     GROUP BY payment_id
) f USING (payment_id)
WHERE p.payment_status = 'SUCCESS'
GROUP BY r.hotel_id, p.payment_time::date;

-- ---------------------------------------------------------------------
-- 3. BÁO CÁO DOANH THU (UC-17)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_revenue_report(
    p_hotel BIGINT, p_from DATE, p_to DATE)
RETURNS TABLE (
    revenue_date DATE, total_paid NUMERIC,
    total_refunded NUMERIC, net_revenue NUMERIC)
AS $$
    SELECT revenue_date, total_paid, total_refunded, net_revenue
      FROM v_daily_revenue
     WHERE hotel_id = p_hotel
       AND revenue_date BETWEEN p_from AND p_to
     ORDER BY revenue_date;
$$ LANGUAGE sql STABLE;

-- ---------------------------------------------------------------------
-- 4. BÁO CÁO CÔNG SUẤT (UC-18)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_occupancy_report(
    p_hotel BIGINT, p_from DATE, p_to DATE)
RETURNS TABLE (
    night DATE, rooms_total INT, rooms_used INT, occupancy_pct NUMERIC)
AS $$
    WITH t AS (
        SELECT count(*)::int AS n
          FROM rooms
         WHERE hotel_id = p_hotel AND room_status = 'ACTIVE'
    )
    SELECT
        d::date AS night,
        t.n,
        (SELECT count(*)::int
           FROM reservation_rooms rr
           JOIN reservations rs USING (reservation_id)
          WHERE rs.hotel_id = p_hotel
            AND rr.room_booking_status IN ('ACTIVE','COMPLETED')
            AND d::date >= rr.checkin_date
            AND d::date <  rr.checkout_date),
        ROUND(
            100.0 *
            (SELECT count(*)
               FROM reservation_rooms rr
               JOIN reservations rs USING (reservation_id)
              WHERE rs.hotel_id = p_hotel
                AND rr.room_booking_status IN ('ACTIVE','COMPLETED')
                AND d::date >= rr.checkin_date
                AND d::date <  rr.checkout_date)
            / NULLIF(t.n, 0),
            2)
      FROM t,
           generate_series(p_from, p_to - 1, interval '1 day') d;
$$ LANGUAGE sql STABLE;

-- ---------------------------------------------------------------------
-- 5. CHI TIẾT ĐẶT PHÒNG
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_reservation_details AS
SELECT
    r.reservation_id,
    r.reservation_code,
    h.hotel_name,
    c.full_name AS customer_name,
    e.full_name AS employee_name,
    rr.reservation_room_id,
    rt.type_name,
    rm.room_number,
    rr.guest_count,
    rr.checkin_date,
    rr.checkout_date,
    rr.nightly_price,
    (rr.checkout_date - rr.checkin_date) AS total_nights,
    rr.nightly_price * (rr.checkout_date - rr.checkin_date) AS room_total,
    r.reservation_status,
    rr.room_booking_status
FROM reservations r
JOIN hotels h     ON r.hotel_id = h.hotel_id
JOIN customers c  ON r.customer_id = c.customer_id
LEFT JOIN employees e ON r.employee_id = e.employee_id
JOIN reservation_rooms rr ON r.reservation_id = rr.reservation_id
JOIN room_types rt ON rr.room_type_id = rt.room_type_id
LEFT JOIN rooms rm ON rr.room_id = rm.room_id;