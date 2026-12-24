\echo '>>> 00: Tạo CSDL'
\ir CSDL/00_create_database.sql
\connect "Hotel_Booking"

\echo '>>> 01-07: Extension, bảng, index, hàm, trigger, thủ tục, view'
\ir CSDL/01_extensions_and_drop.sql
\ir CSDL/02_create_tables.sql
\ir CSDL/03_create_indexes.sql
\ir CSDL/04_functions_utils.sql
\ir CSDL/05_triggers.sql
\ir CSDL/06_procedures_business.sql
\ir CSDL/07_views_reports.sql

\echo '>>> 12: Dữ liệu mẫu'
\ir CSDL/12_insert_seed_data.sql

\echo '>>> 08-10: Truy vấn, phân quyền, kiểm thử'
\ir CSDL/08_queries_business.sql
\ir CSDL/09_permissions_security.sql
\set ON_ERROR_STOP off
\ir CSDL/10_audit_testing.sql
\set ON_ERROR_STOP on