-- =====================================================================
-- INDEX CHO KHÓA NGOẠI VÀ TRUY VẤN THƯỜNG DÙNG
-- =====================================================================

CREATE INDEX ix_room_types_hotel   ON room_types(hotel_id);
CREATE INDEX ix_rooms_type         ON rooms(room_type_id);
CREATE INDEX ix_rate_type          ON rate_plans(room_type_id, valid_from, valid_to);
CREATE INDEX ix_emp_hotel          ON employees(hotel_id);
CREATE INDEX ix_res_hotel          ON reservations(hotel_id);
CREATE INDEX ix_res_customer       ON reservations(customer_id);
CREATE INDEX ix_res_status_dates   ON reservations(reservation_status, expected_checkin, expected_checkout);
CREATE INDEX ix_rr_reservation     ON reservation_rooms(reservation_id);
CREATE INDEX ix_rr_type_dates      ON reservation_rooms(room_type_id, checkin_date, checkout_date) WHERE room_booking_status='ACTIVE';
CREATE INDEX ix_assign_rr          ON room_assignments(reservation_room_id);
CREATE INDEX ix_guest_rr           ON reservation_guests(reservation_room_id);
CREATE INDEX ix_contact_res        ON reservation_contacts(reservation_id);
CREATE INDEX ix_change_rr          ON reservation_change_requests(reservation_room_id);
CREATE INDEX ix_hist_res           ON reservation_status_history(reservation_id);
CREATE INDEX ix_pay_res            ON payments(reservation_id);
CREATE INDEX ix_pay_time           ON payments(payment_time) WHERE payment_status='SUCCESS';
CREATE INDEX ix_refund_pay         ON refunds(payment_id);
CREATE INDEX ix_service_hotel      ON services(hotel_id);
CREATE INDEX ix_usage_rr           ON service_usages(reservation_room_id);
CREATE INDEX ix_incident_res       ON incident_reports(reservation_id);
CREATE INDEX ix_handover_res       ON handover_records(reservation_id);
CREATE INDEX ix_handover_to        ON handover_records(received_by, handover_status);
CREATE INDEX ix_log_account_time   ON activity_logs(account_id, created_at DESC);
CREATE INDEX ix_log_time           ON activity_logs(created_at DESC);