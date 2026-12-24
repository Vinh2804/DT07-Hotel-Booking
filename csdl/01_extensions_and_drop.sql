CREATE EXTENSION IF NOT EXISTS btree_gist;

DROP TABLE IF EXISTS backup_records, activity_logs, incident_reports, handover_records,
    service_usages, services, refunds, payments, reservation_status_history,
    reservation_change_requests, reservation_contacts, reservation_guests,
    room_assignments, reservation_rooms, reservations, accounts, roles, employees,
    customers, rate_plans, rooms, room_types, hotels CASCADE;