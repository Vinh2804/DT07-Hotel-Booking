-- =====================================================================
-- 12_insert_seed_data.sql — FULL DATA FROM CSV
-- Gồm: 5 hotels, 20 room_types, 100 rooms, 457 customers,
--      roles, employees, accounts, services, 7 reservations mẫu
--
-- ⚠️ LƯU Ý:
--   1. Dùng OVERRIDING SYSTEM VALUE để nạp ID tường minh từ CSV
--   2. Cuối file reset sequence → tránh trùng ID khi insert mới
--   3. customers.csv của bạn dừng ở row 457 → nếu có nhiều hơn,
--      append thêm vào giữa batch 401-457
-- =====================================================================

BEGIN;

-- =====================================================================
-- 1. HOTELS (5) — tạo mới vì CSV không có (dẫn xuất từ room_types)
-- =====================================================================
INSERT INTO hotels (hotel_code, hotel_name, address, city, phone, email, hotel_status) VALUES
('HN01', 'Khách sạn Hà Nội 1', '12 Lý Thường Kiệt',  'Hà Nội',     '0241234567', 'hn1@hotel.vn', 'ACTIVE'),
('HN02', 'Khách sạn Hà Nội 2', '45 Hai Bà Trưng',     'Hà Nội',     '0241234568', 'hn2@hotel.vn', 'ACTIVE'),
('HN03', 'Khách sạn Hà Nội 3', '78 Trần Hưng Đạo',    'Hà Nội',     '0241234569', 'hn3@hotel.vn', 'ACTIVE'),
('SG01', 'Khách sạn Sài Gòn 1', '100 Lê Lợi',         'Hồ Chí Minh','0281234567', 'sg1@hotel.vn', 'ACTIVE'),
('SG02', 'Khách sạn Sài Gòn 2', '250 Nguyễn Huệ',     'Hồ Chí Minh','0281234568', 'sg2@hotel.vn', 'ACTIVE');

-- =====================================================================
-- 2. ROOM_TYPES (20) — từ room_types.csv
-- =====================================================================
INSERT INTO room_types (room_type_id, hotel_id, type_name, description, capacity, base_price, created_at)
OVERRIDING SYSTEM VALUE VALUES
(1,  1, 'Standard', 'Phòng Standard tiện nghi', 2,  500000, '2026-01-01 08:00:00'),
(2,  1, 'Deluxe',   'Phòng Deluxe tiện nghi',   2,  900000, '2026-01-01 08:00:00'),
(3,  1, 'Family',   'Phòng Family tiện nghi',   4, 1500000, '2026-01-01 08:00:00'),
(4,  1, 'Suite',    'Phòng Suite tiện nghi',    2, 2500000, '2026-01-01 08:00:00'),
(5,  2, 'Standard', 'Phòng Standard tiện nghi', 2,  500000, '2026-01-01 08:00:00'),
(6,  2, 'Deluxe',   'Phòng Deluxe tiện nghi',   2,  900000, '2026-01-01 08:00:00'),
(7,  2, 'Family',   'Phòng Family tiện nghi',   4, 1500000, '2026-01-01 08:00:00'),
(8,  2, 'Suite',    'Phòng Suite tiện nghi',    2, 2500000, '2026-01-01 08:00:00'),
(9,  3, 'Standard', 'Phòng Standard tiện nghi', 2,  500000, '2026-01-01 08:00:00'),
(10, 3, 'Deluxe',   'Phòng Deluxe tiện nghi',   2,  900000, '2026-01-01 08:00:00'),
(11, 3, 'Family',   'Phòng Family tiện nghi',   4, 1500000, '2026-01-01 08:00:00'),
(12, 3, 'Suite',    'Phòng Suite tiện nghi',    2, 2500000, '2026-01-01 08:00:00'),
(13, 4, 'Standard', 'Phòng Standard tiện nghi', 2,  500000, '2026-01-01 08:00:00'),
(14, 4, 'Deluxe',   'Phòng Deluxe tiện nghi',   2,  900000, '2026-01-01 08:00:00'),
(15, 4, 'Family',   'Phòng Family tiện nghi',   4, 1500000, '2026-01-01 08:00:00'),
(16, 4, 'Suite',    'Phòng Suite tiện nghi',    2, 2500000, '2026-01-01 08:00:00'),
(17, 5, 'Standard', 'Phòng Standard tiện nghi', 2,  500000, '2026-01-01 08:00:00'),
(18, 5, 'Deluxe',   'Phòng Deluxe tiện nghi',   2,  900000, '2026-01-01 08:00:00'),
(19, 5, 'Family',   'Phòng Family tiện nghi',   4, 1500000, '2026-01-01 08:00:00'),
(20, 5, 'Suite',    'Phòng Suite tiện nghi',    2, 2500000, '2026-01-01 08:00:00');

-- =====================================================================
-- 3. ROOMS (100) — từ rooms.csv
-- Mapping hotel_id theo room_type_id (1-4→H1, 5-8→H2, 9-12→H3, 13-16→H4, 17-20→H5)
-- =====================================================================
INSERT INTO rooms (room_id, hotel_id, room_type_id, room_number, floor, room_status, note)
OVERRIDING SYSTEM VALUE VALUES
(1,1,1,'101',1,'ACTIVE','Phòng sạch đẹp'),(2,1,1,'201',2,'ACTIVE','Phòng sạch đẹp'),(3,1,1,'301',3,'ACTIVE','Phòng sạch đẹp'),(4,1,1,'401',4,'ACTIVE','Phòng sạch đẹp'),(5,1,1,'501',5,'ACTIVE','Phòng sạch đẹp'),
(6,1,2,'102',1,'ACTIVE','Phòng sạch đẹp'),(7,1,2,'202',2,'ACTIVE','Phòng sạch đẹp'),(8,1,2,'302',3,'ACTIVE','Phòng sạch đẹp'),(9,1,2,'402',4,'ACTIVE','Phòng sạch đẹp'),(10,1,2,'502',5,'ACTIVE','Phòng sạch đẹp'),
(11,1,3,'103',1,'ACTIVE','Phòng sạch đẹp'),(12,1,3,'203',2,'ACTIVE','Phòng sạch đẹp'),(13,1,3,'303',3,'ACTIVE','Phòng sạch đẹp'),(14,1,3,'403',4,'ACTIVE','Phòng sạch đẹp'),(15,1,3,'503',5,'ACTIVE','Phòng sạch đẹp'),
(16,1,4,'104',1,'ACTIVE','Phòng sạch đẹp'),(17,1,4,'204',2,'ACTIVE','Phòng sạch đẹp'),(18,1,4,'304',3,'ACTIVE','Phòng sạch đẹp'),(19,1,4,'404',4,'ACTIVE','Phòng sạch đẹp'),(20,1,4,'504',5,'ACTIVE','Phòng sạch đẹp'),
(21,2,5,'105',1,'ACTIVE','Phòng sạch đẹp'),(22,2,5,'205',2,'ACTIVE','Phòng sạch đẹp'),(23,2,5,'305',3,'ACTIVE','Phòng sạch đẹp'),(24,2,5,'405',4,'ACTIVE','Phòng sạch đẹp'),(25,2,5,'505',5,'ACTIVE','Phòng sạch đẹp'),
(26,2,6,'106',1,'ACTIVE','Phòng sạch đẹp'),(27,2,6,'206',2,'ACTIVE','Phòng sạch đẹp'),(28,2,6,'306',3,'ACTIVE','Phòng sạch đẹp'),(29,2,6,'406',4,'ACTIVE','Phòng sạch đẹp'),(30,2,6,'506',5,'ACTIVE','Phòng sạch đẹp'),
(31,2,7,'107',1,'ACTIVE','Phòng sạch đẹp'),(32,2,7,'207',2,'ACTIVE','Phòng sạch đẹp'),(33,2,7,'307',3,'ACTIVE','Phòng sạch đẹp'),(34,2,7,'407',4,'ACTIVE','Phòng sạch đẹp'),(35,2,7,'507',5,'ACTIVE','Phòng sạch đẹp'),
(36,2,8,'108',1,'ACTIVE','Phòng sạch đẹp'),(37,2,8,'208',2,'ACTIVE','Phòng sạch đẹp'),(38,2,8,'308',3,'ACTIVE','Phòng sạch đẹp'),(39,2,8,'408',4,'ACTIVE','Phòng sạch đẹp'),(40,2,8,'508',5,'ACTIVE','Phòng sạch đẹp'),
(41,3,9,'109',1,'ACTIVE','Phòng sạch đẹp'),(42,3,9,'209',2,'ACTIVE','Phòng sạch đẹp'),(43,3,9,'309',3,'ACTIVE','Phòng sạch đẹp'),(44,3,9,'409',4,'ACTIVE','Phòng sạch đẹp'),(45,3,9,'509',5,'ACTIVE','Phòng sạch đẹp'),
(46,3,10,'110',1,'ACTIVE','Phòng sạch đẹp'),(47,3,10,'210',2,'ACTIVE','Phòng sạch đẹp'),(48,3,10,'310',3,'ACTIVE','Phòng sạch đẹp'),(49,3,10,'410',4,'ACTIVE','Phòng sạch đẹp'),(50,3,10,'510',5,'ACTIVE','Phòng sạch đẹp'),
(51,3,11,'111',1,'ACTIVE','Phòng sạch đẹp'),(52,3,11,'211',2,'ACTIVE','Phòng sạch đẹp'),(53,3,11,'311',3,'ACTIVE','Phòng sạch đẹp'),(54,3,11,'411',4,'ACTIVE','Phòng sạch đẹp'),(55,3,11,'511',5,'ACTIVE','Phòng sạch đẹp'),
(56,3,12,'112',1,'ACTIVE','Phòng sạch đẹp'),(57,3,12,'212',2,'ACTIVE','Phòng sạch đẹp'),(58,3,12,'312',3,'ACTIVE','Phòng sạch đẹp'),(59,3,12,'412',4,'ACTIVE','Phòng sạch đẹp'),(60,3,12,'512',5,'ACTIVE','Phòng sạch đẹp'),
(61,4,13,'113',1,'ACTIVE','Phòng sạch đẹp'),(62,4,13,'213',2,'ACTIVE','Phòng sạch đẹp'),(63,4,13,'313',3,'ACTIVE','Phòng sạch đẹp'),(64,4,13,'413',4,'ACTIVE','Phòng sạch đẹp'),(65,4,13,'513',5,'ACTIVE','Phòng sạch đẹp'),
(66,4,14,'114',1,'ACTIVE','Phòng sạch đẹp'),(67,4,14,'214',2,'ACTIVE','Phòng sạch đẹp'),(68,4,14,'314',3,'ACTIVE','Phòng sạch đẹp'),(69,4,14,'414',4,'ACTIVE','Phòng sạch đẹp'),(70,4,14,'514',5,'ACTIVE','Phòng sạch đẹp'),
(71,4,15,'115',1,'ACTIVE','Phòng sạch đẹp'),(72,4,15,'215',2,'ACTIVE','Phòng sạch đẹp'),(73,4,15,'315',3,'ACTIVE','Phòng sạch đẹp'),(74,4,15,'415',4,'ACTIVE','Phòng sạch đẹp'),(75,4,15,'515',5,'ACTIVE','Phòng sạch đẹp'),
(76,4,16,'116',1,'ACTIVE','Phòng sạch đẹp'),(77,4,16,'216',2,'ACTIVE','Phòng sạch đẹp'),(78,4,16,'316',3,'ACTIVE','Phòng sạch đẹp'),(79,4,16,'416',4,'ACTIVE','Phòng sạch đẹp'),(80,4,16,'516',5,'ACTIVE','Phòng sạch đẹp'),
(81,5,17,'117',1,'ACTIVE','Phòng sạch đẹp'),(82,5,17,'217',2,'ACTIVE','Phòng sạch đẹp'),(83,5,17,'317',3,'ACTIVE','Phòng sạch đẹp'),(84,5,17,'417',4,'ACTIVE','Phòng sạch đẹp'),(85,5,17,'517',5,'ACTIVE','Phòng sạch đẹp'),
(86,5,18,'118',1,'ACTIVE','Phòng sạch đẹp'),(87,5,18,'218',2,'ACTIVE','Phòng sạch đẹp'),(88,5,18,'318',3,'ACTIVE','Phòng sạch đẹp'),(89,5,18,'418',4,'ACTIVE','Phòng sạch đẹp'),(90,5,18,'518',5,'ACTIVE','Phòng sạch đẹp'),
(91,5,19,'119',1,'ACTIVE','Phòng sạch đẹp'),(92,5,19,'219',2,'ACTIVE','Phòng sạch đẹp'),(93,5,19,'319',3,'ACTIVE','Phòng sạch đẹp'),(94,5,19,'419',4,'ACTIVE','Phòng sạch đẹp'),(95,5,19,'519',5,'ACTIVE','Phòng sạch đẹp'),
(96,5,20,'120',1,'ACTIVE','Phòng sạch đẹp'),(97,5,20,'220',2,'ACTIVE','Phòng sạch đẹp'),(98,5,20,'320',3,'ACTIVE','Phòng sạch đẹp'),(99,5,20,'420',4,'ACTIVE','Phòng sạch đẹp'),(100,5,20,'520',5,'ACTIVE','Phòng sạch đẹp');

-- =====================================================================
-- 4. CUSTOMERS (457) — từ customers.csv
-- ⚠️ File CSV của bạn dừng ở row 457 (incomplete address) — nếu có nhiều
--    hơn, thêm vào giữa batch 401-457 với cùng format
-- =====================================================================
INSERT INTO customers (customer_id, full_name, phone, email, address, identity_number, created_at)
OVERRIDING SYSTEM VALUE VALUES
(1,'Bà Nhật Trần','0928728463','khach1@gmail.com','2 Trần Phú Xã Tân Phú Đông thành phố Cần Thơ','041339670711','2026-01-01 09:00:00'),
(2,'Ngọc Nguyễn','0983197857','khach2@gmail.com','6 Hẻm 24 Phố Huỳnh Văn Bánh xã An Khê Gia Lai 25929','023826600539','2026-01-01 09:00:00'),
(3,'Cô Nhật Phạm','0966629388','khach3@gmail.com','Số 9/75 Ngõ 72 Đường Hai Bà Trưng xã An Khê TP. Hải Phòng 76669','021734036506','2026-01-01 09:00:00'),
(4,'Hạnh Nguyễn','0922575562','khach4@gmail.com','Số 1 phố 11, xã Diên Hồng, tỉnh Thái Nguyên','014131994523','2026-01-01 09:00:00'),
(5,'Quý cô Lâm Bùi','0977827638','khach5@gmail.com','5/26/918 Khu 72 phố Phạm Văn Đồng xã Tân Phú Đông Thái Nguyên','037349817734','2026-01-01 09:00:00'),
(6,'Mai Lê','0985329037','khach6@gmail.com','64/255 Khóm 58 Phố số 81 Xã Dương Minh Châu tỉnh Phú Thọ','087128492780','2026-01-01 09:00:00'),
(7,'Kim Đức Nguyễn','0997226012','khach7@gmail.com','Số 68 Ngõ 59 Đường 65, xã Bình Thuận, Tỉnh Khánh Hòa','035868820204','2026-01-01 09:00:00'),
(8,'Dũng Hải Mai','0966306997','khach8@gmail.com','Số 6/81 Khóm 46 30 Tháng 4, Phường Đông Hòa, TP. Cần Thơ','099685126461','2026-01-01 09:00:00'),
(9,'Lâm Phạm','0989089901','khach9@gmail.com','Số 2/56 Ngõ 81 Phố 17 xã Bình Thuận Thành phố Hồ Chí Minh','038582334538','2026-01-01 09:00:00'),
(10,'Hạnh Hoàng','0910872248','khach10@gmail.com','Số 92 Đường số 9 Phường Tân Phú Đông Lạng Sơn 26114','045969119330','2026-01-01 09:00:00'),
(11,'Hồng Bùi','0966722344','khach11@gmail.com','Số 2 đường Huỳnh Tấn Phát xã Bình Thuận TP. Huế','030849621470','2026-01-01 09:00:00'),
(12,'Khoa Thế Phạm','0930868105','khach12@gmail.com','Số 119 Ngõ 55 Đường Hoàng Văn Thụ phường Bình Minh Hưng Yên','053398362082','2026-01-01 09:00:00'),
(13,'Nam Vũ','0955176955','khach13@gmail.com','Số 72 Thống Nhất xã Diên Hồng Phú Thọ 20304','037919795579','2026-01-01 09:00:00'),
(14,'Bác Tú Dương','0960992979','khach14@gmail.com','51/228 Tự Do xã Bình Thuận Thành phố Hà Nội','023199585092','2026-01-01 09:00:00'),
(15,'Vi Hoàng','0956164955','khach15@gmail.com','41/577 Khóm 59 Trần Quang Khải xã Tuy Phước Đông TP. Hà Nội','022485451171','2026-01-01 09:00:00'),
(16,'Hải Hoàng','0915831819','khach16@gmail.com','22 Bạch Đằng Xã Dương Minh Châu Sơn La 97530','087384027113','2026-01-01 09:00:00'),
(17,'Bảo Văn Lê','0926753883','khach17@gmail.com','7/38/202 Khu 41 Phố số 55, xã Tuy Phước Đông, thành phố Cần Thơ','068675770529','2026-01-01 09:00:00'),
(18,'Bảo Lê','0984093639','khach18@gmail.com','15 Đường Võ Thị Sáu, Phường Hoàng Mai, Tỉnh Quảng Trị','058184611066','2026-01-01 09:00:00'),
(19,'Quý cô Phương Đặng','0994374605','khach19@gmail.com','38/473 Dân Chủ Phường Dương Minh Châu thành phố Hà Nội','047990566476','2026-01-01 09:00:00'),
(20,'Trọng Bùi','0987490893','khach20@gmail.com','Số 637 Khóm 23 Trường Chinh Xã Tuy Phước Đông TP. Hà Nội','089488302652','2026-01-01 09:00:00'),
(21,'Lâm Lê','0919335534','khach21@gmail.com','7/62 Lý Thường Kiệt Phường Tuy Phước Đông Thành phố Đà Nẵng','034856528252','2026-01-01 09:00:00'),
(22,'An Trần','0940587988','khach22@gmail.com','564 Khu 49 Phố Độc Lập phường Bình Minh Thành phố Huế','015810026086','2026-01-01 09:00:00'),
(23,'Quý cô Vân Phạm','0941244663','khach23@gmail.com','986 Ngõ 61 Phố số 8 phường An Bình Vĩnh Long','047185675980','2026-01-01 09:00:00'),
(24,'Nhật Xuân Vũ','0947308985','khach24@gmail.com','399 Quang Trung, Phường Bình Minh, tỉnh Lào Cai','022508157429','2026-01-01 09:00:00'),
(25,'Tùng Đức Bùi','0958966946','khach25@gmail.com','Số 669 đường Hòa Bình Phường Bình Thuận tỉnh Lai Châu','068782560971','2026-01-01 09:00:00'),
(26,'Nhật Bùi','0957683626','khach26@gmail.com','Số 8/75 Đinh Tiên Hoàng Phường An Nhơn Tỉnh Lào Cai','030497478786','2026-01-01 09:00:00'),
(27,'Nhật Đặng','0945833156','khach27@gmail.com','Số 527 Hẻm 66 Phố số 9, Phường Tuy Phước Đông, Tuyên Quang','036819595113','2026-01-01 09:00:00'),
(28,'Bảo Vũ','0996977837','khach28@gmail.com','9 Hẻm 19 Đường Lý Tự Trọng Xã Bình Minh Lâm Đồng 23765','099833953718','2026-01-01 09:00:00'),
(29,'Anh Phúc Nguyễn','0995225343','khach29@gmail.com','Số 1/68/165 Phố Huỳnh Tấn Phát Xã Tân Phú Đông tỉnh Quảng Trị','019754049436','2026-01-01 09:00:00'),
(30,'Bảo Trí Phạm','0942857966','khach30@gmail.com','7/97 phố số 17, Phường Tuy Phước Đông, tỉnh Quảng Trị','031673528321','2026-01-01 09:00:00'),
(31,'Bảo Hoàng Đặng','0960929647','khach31@gmail.com','5/18/606 đường số 87 phường Diên Hồng Lào Cai 15352','030596348124','2026-01-01 09:00:00'),
(32,'Hạnh Hải Bùi','0984752529','khach32@gmail.com','Số 2 phố Hoàng Văn Thụ, xã An Hải, Lai Châu','044787194506','2026-01-01 09:00:00'),
(33,'Bác Hoàng Mai','0953524491','khach33@gmail.com','Số 3/37 Đinh Bộ Lĩnh xã Tân An Bắc Ninh 85293','038835098955','2026-01-01 09:00:00'),
(34,'Quý cô Hà Trần','0914308421','khach34@gmail.com','9/47/385 Đường số 72, Phường An Phú, Thành phố Đà Nẵng','017345938494','2026-01-01 09:00:00'),
(35,'Hà Lê','0945935572','khach35@gmail.com','454 Hẻm 68 Phố số 30 Xã Đông Hòa Sơn La 30555','050530747414','2026-01-01 09:00:00'),
(36,'Quang Vũ','0986125617','khach36@gmail.com','5/94 Ngõ 51 Điện Biên Phủ, xã An Nhơn, Khánh Hòa','018326541099','2026-01-01 09:00:00'),
(37,'Bà Mai Vũ','0997971488','khach37@gmail.com','Số 2/74 Khu 91 Phan Chu Trinh Xã Hòa Thành Lạng Sơn','050328306011','2026-01-01 09:00:00'),
(38,'Minh Tấn Bùi','0996282117','khach38@gmail.com','26/381 Lê Thánh Tôn phường An Hải thành phố Cần Thơ','073524806516','2026-01-01 09:00:00'),
(39,'Vũ Hải Mai','0945551614','khach39@gmail.com','Số 47 Phạm Thế Hiển, Phường Tuy Phước Đông, tỉnh An Giang','068253407200','2026-01-01 09:00:00'),
(40,'Khoa Mai','0985345555','khach40@gmail.com','240 đường Lê Quang Định phường Đông Hải tỉnh Hưng Yên','027364814270','2026-01-01 09:00:00'),
(41,'Tú Phạm','0988461803','khach41@gmail.com','Số 20 Lê Quang Định Phường An Nhơn thành phố Hồ Chí Minh 65076','078382116655','2026-01-01 09:00:00'),
(42,'Minh Hữu Nguyễn','0963606628','khach42@gmail.com','Số 70 Hẻm 29 Phố 35, phường An Nhơn, thành phố Hải Phòng','064726563708','2026-01-01 09:00:00'),
(43,'Dương Trần','0928566572','khach43@gmail.com','91 Ngõ 59 phố 87 Phường Hoàng Mai TP. Đà Nẵng','056335493870','2026-01-01 09:00:00'),
(44,'Bảo Vũ','0922201654','khach44@gmail.com','3/65/144 Khóm 73 Phạm Hùng Xã An Hải Thành phố Hải Phòng 86341','075629908599','2026-01-01 09:00:00'),
(45,'Trung Tấn Nguyễn','0930514014','khach45@gmail.com','Số 70/425 Đường số 59 xã Dương Minh Châu thành phố Cần Thơ','016217734861','2026-01-01 09:00:00'),
(46,'Anh Phúc Bùi','0966661351','khach46@gmail.com','Số 24/692 Phố 24, xã Bình Thuận, tỉnh Lâm Đồng','090271779360','2026-01-01 09:00:00'),
(47,'Nam Vũ','0961642594','khach47@gmail.com','Số 5/91 Phố 56 Xã Long Bình Thành phố Cần Thơ 59353','086168212356','2026-01-01 09:00:00'),
(48,'Yến Đặng','0972820592','khach48@gmail.com','Số 4/50 Phố 38 phường Hòa Thành Quảng Ninh 26793','058739830322','2026-01-01 09:00:00'),
(49,'Dương Lê','0984252722','khach49@gmail.com','Số 1/21 Ngõ 44 Đường số 1 Xã Long Bình Tỉnh Hưng Yên 90878','077369953851','2026-01-01 09:00:00'),
(50,'Lâm Mai','0925374874','khach50@gmail.com','Số 5/60/244 Khu 86 phố Lý Tự Trọng, xã An Hải, thành phố Huế','011830448745','2026-01-01 09:00:00'),
(51,'Bác Quang Lê','0945812670','khach51@gmail.com','Số 899 Khu 40 Đường Lý Thường Kiệt Xã Hòa Thành Tỉnh Quảng Ngãi','097676567501','2026-01-01 09:00:00'),
(52,'Thảo Nguyễn','0924972279','khach52@gmail.com','12/608 Hẻm 61 Phố Nguyễn Huệ, Xã An Nhơn, TP. Cần Thơ','092465260635','2026-01-01 09:00:00'),
(53,'Lan Lê','0931227574','khach53@gmail.com','2/65/424 Hẻm 66 Độc Lập phường An Khê TP. Cần Thơ 04404','047566825638','2026-01-01 09:00:00'),
(54,'Thành Lê','0945351479','khach54@gmail.com','Số 2/76/860 đường Trần Quốc Toản, Xã Đông Hòa, thành phố Hải Phòng','068103484630','2026-01-01 09:00:00'),
(55,'Vi Đặng','0933978249','khach55@gmail.com','963 Khóm 15 Đường số 86 phường An Bình Thành phố Đà Nẵng 31760','074918150683','2026-01-01 09:00:00'),
(56,'Ngọc Phạm','0993926371','khach56@gmail.com','79 Lê Thánh Tôn, phường Đông Hải, tỉnh Đồng Tháp','074214257751','2026-01-01 09:00:00'),
(57,'Chị Mai Dương','0978137358','khach57@gmail.com','Số 13 phố Nguyễn Du, Phường Tuy Phước Đông, Thành phố Hải Phòng','048786066793','2026-01-01 09:00:00'),
(58,'Kim Đức Bùi','0930513739','khach58@gmail.com','8 phố số 81 phường Hoàng Mai Tỉnh Bắc Ninh 49859','087313579170','2026-01-01 09:00:00'),
(59,'Bà Bảo Phạm','0931682744','khach59@gmail.com','5/44/132 Phố số 10, xã An Phú, Hưng Yên','057918739736','2026-01-01 09:00:00'),
(60,'Khoa Hoàng Trần','0981182864','khach60@gmail.com','Số 77 Hẻm 13 Đường số 81 Xã Tuy Phước Đông Tỉnh Tây Ninh 83323','079936043811','2026-01-01 09:00:00'),
(61,'Bác Trung Bùi','0953507489','khach61@gmail.com','2/91/228 Phố số 46 phường An Phú TP. Hà Nội 30326','010743111853','2026-01-01 09:00:00'),
(62,'Nhật Hải Vũ','0925014631','khach62@gmail.com','2 phố 75 xã An Nhơn Thành phố Cần Thơ 85475','072120912992','2026-01-01 09:00:00'),
(63,'Dũng Dương','0951273847','khach63@gmail.com','Số 570 phố Đinh Bộ Lĩnh, xã Hoàng Mai, tỉnh An Giang','056992994062','2026-01-01 09:00:00'),
(64,'Vũ Trần','0942329237','khach64@gmail.com','50 Hẻm 83 Đường Lê Văn Sỹ Xã Đông Hải Tỉnh Thanh Hóa','040162196678','2026-01-01 09:00:00'),
(65,'Phương Mai','0921496211','khach65@gmail.com','Số 26/327 Khu 92 Nguyễn Tất Thành, xã Hòa Bình, Lào Cai','082184564737','2026-01-01 09:00:00'),
(66,'Nam Hoàng Trần','0919289546','khach66@gmail.com','Số 6/76/554 Đường số 9 xã Đông Hải Hà Tĩnh','072976198296','2026-01-01 09:00:00'),
(67,'Hải Trần','0926879290','khach67@gmail.com','1 Đường Nguyễn Tất Thành xã Tân An Quảng Ninh 06913','078922308461','2026-01-01 09:00:00'),
(68,'Anh Minh Lê','0973791320','khach68@gmail.com','6/69/252 Hẻm 79 Phố số 51 phường Hòa Bình thành phố Hà Nội 18855','026808402051','2026-01-01 09:00:00'),
(69,'Anh Đặng','0945575298','khach69@gmail.com','2/37/262 Khu 78 Đường Phạm Ngũ Lão, Xã Hoàng Mai, thành phố Hồ Chí Minh','080277303722','2026-01-01 09:00:00'),
(70,'Bác Quang Bùi','0966792612','khach70@gmail.com','Số 33 Ngõ 16 đường Thống Nhất Xã Bình Thuận Tuyên Quang 73032','077751325257','2026-01-01 09:00:00'),
(71,'Khoa Hoàng Nguyễn','0936998038','khach71@gmail.com','932 Hòa Bình, phường Hòa Bình, Tỉnh Thái Nguyên','037679064766','2026-01-01 09:00:00'),
(72,'Huy Mai Nguyễn','0997225156','khach72@gmail.com','88/223 đường Lý Tự Trọng Phường Đông Hòa Cao Bằng 03317','049528414718','2026-01-01 09:00:00'),
(73,'Kim Hoàng','0979467853','khach73@gmail.com','219 Hoàng Hoa Thám, Xã An Phú, Đồng Tháp','057570406376','2026-01-01 09:00:00'),
(74,'Xuân Phạm','0943273328','khach74@gmail.com','Số 6 Khu 96 phố Nguyễn Hữu Cảnh xã An Bình Thành phố Hồ Chí Minh','067229927269','2026-01-01 09:00:00'),
(75,'Linh Trần','0955377076','khach75@gmail.com','Số 94/563 Ngõ 13 Phạm Văn Đồng, Phường Tuy Phước Đông, TP. Hà Nội','038168747287','2026-01-01 09:00:00'),
(76,'Chị Xuân Hoàng','0984346088','khach76@gmail.com','364 đường số 9 Phường Dương Minh Châu tỉnh An Giang 90109','012731691672','2026-01-01 09:00:00'),
(77,'Tú Vũ','0939557077','khach77@gmail.com','Số 1/22 Hẻm 12 Phố Nguyễn Trãi Xã Hòa Bình tỉnh Vĩnh Long','039731832764','2026-01-01 09:00:00'),
(78,'Tú Bùi','0994705205','khach78@gmail.com','Số 8 Điện Biên Phủ phường Hòa Bình tỉnh Ninh Bình','010176228245','2026-01-01 09:00:00'),
(79,'Cô Bảo Nguyễn','0919046318','khach79@gmail.com','9/88/775 đường 23 Xã Tân An thành phố Hà Nội','017345824373','2026-01-01 09:00:00'),
(80,'Nam Bùi','0919510312','khach80@gmail.com','25 Ngô Quyền xã Đông Hòa Thành phố Đà Nẵng 40994','014454794895','2026-01-01 09:00:00'),
(81,'Hạnh Đức Đặng','0947376585','khach81@gmail.com','Số 627 Khóm 39 đường số 4, xã Tân Phú Đông, Tỉnh Quảng Ngãi','075355555531','2026-01-01 09:00:00'),
(82,'Khoa Mai','0938754377','khach82@gmail.com','Số 2/50/549 Trần Não phường Hoàng Mai thành phố Hải Phòng','095621209849','2026-01-01 09:00:00'),
(83,'Ông Tùng Vũ','0986644106','khach83@gmail.com','5/41 Đường Phan Đình Phùng phường Tân Phú Đông Thành phố Cần Thơ 34303','079242068763','2026-01-01 09:00:00'),
(84,'Hồng Phạm','0942614537','khach84@gmail.com','Số 2/31 Đường Phạm Ngũ Lão phường Đông Hải TP. Hồ Chí Minh','083607526654','2026-01-01 09:00:00'),
(85,'Quý cô Khoa Lê','0964634663','khach85@gmail.com','Số 4 Đường số 84, Phường Long Bình, Quảng Ngãi','070967043303','2026-01-01 09:00:00'),
(86,'Trung Quang Nguyễn','0923009833','khach86@gmail.com','Số 91 Ngõ 95 Đường 78 xã Tân An Thành phố Hồ Chí Minh 35419','034201281557','2026-01-01 09:00:00'),
(87,'Quang Nguyễn','0957553014','khach87@gmail.com','Số 8 Ngõ 97 đường 23 xã Bình Thuận Thành phố Huế','094562837684','2026-01-01 09:00:00'),
(88,'Thảo Dương','0972682989','khach88@gmail.com','7/75 Phan Văn Trị phường Hòa Thành Thành phố Hà Nội','064541417711','2026-01-01 09:00:00'),
(89,'Quý cô Chi Dương','0997705310','khach89@gmail.com','803 Khu 98 đường Thống Nhất, xã Bình Minh, Nghệ An','016823019672','2026-01-01 09:00:00'),
(90,'Phương Hoàng Dương','0918135295','khach90@gmail.com','Số 1/39 Phố Phạm Văn Đồng Xã Dương Minh Châu Thành phố Cần Thơ 98735','092205675387','2026-01-01 09:00:00'),
(91,'Hồng Nguyễn','0955540424','khach91@gmail.com','92 phố Lê Đức Thọ phường An Phú thành phố Đà Nẵng','061881913386','2026-01-01 09:00:00'),
(92,'Cô Hà Nguyễn','0935714784','khach92@gmail.com','Số 2/86 Đường 35 Xã An Bình Tỉnh Hưng Yên 94177','023366992705','2026-01-01 09:00:00'),
(93,'Khoa Dương','0970211891','khach93@gmail.com','Số 76/574 Bà Triệu, Xã An Hải, tỉnh Vĩnh Long','034675832441','2026-01-01 09:00:00'),
(94,'Quang Trần','0934627347','khach94@gmail.com','Số 12/286 Ngõ 45 Phố 88 Xã An Hải Ninh Bình','027552991960','2026-01-01 09:00:00'),
(95,'Anh Huy Lê','0943528453','khach95@gmail.com','Số 99 Khóm 76 đường 50 Xã Tuy Phước Đông tỉnh Bắc Ninh 30162','045596743109','2026-01-01 09:00:00'),
(96,'Trung Lê','0983863413','khach96@gmail.com','Số 6/41/755 Đường số 1, Phường An Hải, TP. Hồ Chí Minh','019575808013','2026-01-01 09:00:00'),
(97,'Bác Hoàng Lê','0997529405','khach97@gmail.com','4/67 Hùng Vương, xã An Phú, Thành phố Hồ Chí Minh','022154318806','2026-01-01 09:00:00'),
(98,'Dũng Mai','0911980765','khach98@gmail.com','65 Đường số 77, phường An Khê, Thanh Hóa','079997677788','2026-01-01 09:00:00'),
(99,'Khoa Thị Phạm','0941726318','khach99@gmail.com','14 Hẻm 55 Phan Xích Long, Phường Tuy Phước Đông, Tỉnh Gia Lai','021909134796','2026-01-01 09:00:00'),
(100,'Bà Vi Hoàng','0975181648','khach100@gmail.com','Số 106 Đường Lê Văn Việt Xã Hòa Thành Nghệ An 56796','031536383774','2026-01-01 09:00:00'),
(101,'Cô Bảo Lê','0963826716','khach101@gmail.com','95 Hẻm 95 phố số 32, xã Tân An, tỉnh Điện Biên','071329509408','2026-01-01 09:00:00'),
(102,'Thành Dương','0960864911','khach102@gmail.com','Số 616 đường 54 phường Bình Thuận TP. Hà Nội','017276777762','2026-01-01 09:00:00'),
(103,'Cô Hải Bùi','0945594951','khach103@gmail.com','1/68 Ngõ 53 Tự Do, Xã Bình Minh, thành phố Hồ Chí Minh','010519212169','2026-01-01 09:00:00'),
(104,'Bảo Hữu Lê','0966775103','khach104@gmail.com','28 phố Lý Tự Trọng phường Tân Phú Đông Nghệ An','068406284028','2026-01-01 09:00:00'),
(105,'Ông Nam Phạm','0984593961','khach105@gmail.com','Số 44 Khu 67 phố Lê Duẩn xã Dương Minh Châu thành phố Huế','099884374109','2026-01-01 09:00:00'),
(106,'Khoa Văn Hoàng','0975319931','khach106@gmail.com','Số 29 Hai Bà Trưng xã Tuy Phước Đông An Giang 45595','094871385010','2026-01-01 09:00:00'),
(107,'Cô Xuân Đặng','0949823450','khach107@gmail.com','8 Hẻm 18 30 Tháng 4 Xã Hoàng Mai Tây Ninh 20389','029303901283','2026-01-01 09:00:00'),
(108,'Quý ông Anh Vũ','0987736262','khach108@gmail.com','Số 82 Ngõ 71 đường 61 xã An Bình Thành phố Huế','037162795957','2026-01-01 09:00:00'),
(109,'Khoa Phạm','0952091325','khach109@gmail.com','392 Ngõ 33 Phố 23, xã Dương Minh Châu, Thành phố Hải Phòng','079165452690','2026-01-01 09:00:00'),
(110,'Ông Hưng Hoàng','0988406989','khach110@gmail.com','53/236 Khu 17 Phố số 6 phường Bình Minh Gia Lai','017153839920','2026-01-01 09:00:00'),
(111,'Ánh Trần','0981286543','khach111@gmail.com','14/522 Hẻm 49 Đường số 2 xã Dương Minh Châu thành phố Cần Thơ','071639931481','2026-01-01 09:00:00'),
(112,'Ông Hưng Phạm','0978159587','khach112@gmail.com','Số 49/561 phố Pasteur phường Hòa Bình Bắc Ninh 22049','030161073976','2026-01-01 09:00:00'),
(113,'Hương Đặng','0919196777','khach113@gmail.com','9 Khu 86 Hùng Vương phường Hòa Bình TP. Hải Phòng','020299528037','2026-01-01 09:00:00'),
(114,'Vân Lê','0941568532','khach114@gmail.com','Số 96/775 Khóm 30 Nguyễn Hữu Cảnh, Xã Tân An, tỉnh Lào Cai','086172972420','2026-01-01 09:00:00'),
(115,'Phúc Thị Vũ','0986460539','khach115@gmail.com','Số 98/521 đường Lê Thánh Tôn xã Tuy Phước Đông Thành phố Huế','061228727266','2026-01-01 09:00:00'),
(116,'Khoa Đặng','0989795010','khach116@gmail.com','96 Phạm Hùng Xã Tân An thành phố Cần Thơ','041721609600','2026-01-01 09:00:00'),
(117,'Bảo Nguyễn','0921003626','khach117@gmail.com','4/41/272 phố số 9 Phường An Nhơn thành phố Huế','015765055833','2026-01-01 09:00:00'),
(118,'Hạnh Mai','0988339168','khach118@gmail.com','34 Ngõ 45 Phạm Ngũ Lão Phường Đông Hải tỉnh Tuyên Quang 90011','063805849060','2026-01-01 09:00:00'),
(119,'Quý cô Hạnh Mai','0952462441','khach119@gmail.com','Số 486 Phố 28 xã Bình Minh thành phố Hà Nội','082661333669','2026-01-01 09:00:00'),
(120,'Hải Tấn Nguyễn','0999889098','khach120@gmail.com','Số 6/19 Hẻm 10 Đường 45 xã An Khê TP. Đà Nẵng 78197','043319321646','2026-01-01 09:00:00'),
(121,'Bảo Phú Nguyễn','0945650176','khach121@gmail.com','Số 4/70 Khu 22 đường 17, phường An Hải, Thành phố Hồ Chí Minh','050356287095','2026-01-01 09:00:00'),
(122,'Cô Mai Nguyễn','0996637649','khach122@gmail.com','85/205 đường số 68, Xã An Khê, Tỉnh Sơn La','060240529481','2026-01-01 09:00:00'),
(123,'Linh Mai','0952436584','khach123@gmail.com','97/116 Hẻm 48 phố 14, Phường An Khê, thành phố Huế','048590941149','2026-01-01 09:00:00'),
(124,'Hạnh Quang Hoàng','0971510041','khach124@gmail.com','Số 63/319 Nguyễn Thị Minh Khai, Xã An Nhơn, thành phố Cần Thơ','019110002396','2026-01-01 09:00:00'),
(125,'Châu Văn Hoàng','0923419256','khach125@gmail.com','Số 8/31/841 Nguyễn Huệ Xã Hòa Thành Lâm Đồng','089704509817','2026-01-01 09:00:00'),
(126,'Châu Nguyễn','0938609087','khach126@gmail.com','Số 3/28/902 phố Nguyễn Văn Linh xã Hoàng Mai Tỉnh Ninh Bình 57595','019677280546','2026-01-01 09:00:00'),
(127,'Nhật Bùi','0927778019','khach127@gmail.com','386 Hẻm 95 Bà Triệu, phường An Hải, Tỉnh Tuyên Quang','074384756779','2026-01-01 09:00:00'),
(128,'Hạnh Tấn Hoàng','0942787299','khach128@gmail.com','Số 76 đường 76 xã Đông Hòa Cà Mau','054173864104','2026-01-01 09:00:00'),
(129,'Thành Trần','0931172421','khach129@gmail.com','43 Phạm Văn Đồng, Phường Hoàng Mai, Thành phố Huế','057406002884','2026-01-01 09:00:00'),
(130,'Quý cô Nhật Lê','0982909480','khach130@gmail.com','76/565 Khu 41 Phố Tôn Đức Thắng Phường An Hải Quảng Trị','066995226828','2026-01-01 09:00:00'),
(131,'Ánh Đặng','0997775215','khach131@gmail.com','8 Nguyễn Văn Cừ xã An Bình tỉnh Đồng Nai 87047','048756783995','2026-01-01 09:00:00'),
(132,'Hải Dương','0999639081','khach132@gmail.com','75 Đường 83, xã Bình Minh, Điện Biên','077108399996','2026-01-01 09:00:00'),
(133,'Bà Thảo Mai','0999038526','khach133@gmail.com','Số 7/43/159 Đường Nam Kỳ Khởi Nghĩa, Phường Bình Thuận, TP. Đà Nẵng','080421455482','2026-01-01 09:00:00'),
(134,'Cô Vi Vũ','0945496015','khach134@gmail.com','5 Đường số 48 Phường Đông Hòa thành phố Hồ Chí Minh 81900','023244193987','2026-01-01 09:00:00'),
(135,'Chị An Nguyễn','0984252420','khach135@gmail.com','Số 104 Lê Thánh Tôn, Phường Hoàng Mai, Tỉnh Sơn La','024214929002','2026-01-01 09:00:00'),
(136,'Nhật Bùi','0947816686','khach136@gmail.com','549 Hoàng Văn Thụ xã An Hải tỉnh Tuyên Quang','029392431670','2026-01-01 09:00:00'),
(137,'Hạnh Bùi','0956020613','khach137@gmail.com','Số 8/26 Hẻm 74 Lê Lai Phường An Nhơn TP. Hải Phòng','087326161867','2026-01-01 09:00:00'),
(138,'Hà Tấn Lê','0995125977','khach138@gmail.com','788 Ngõ 97 Hoàng Hoa Thám phường Tân An Lâm Đồng 67081','036838194420','2026-01-01 09:00:00'),
(139,'Trọng Bùi','0975569635','khach139@gmail.com','Số 453 Khu 19 phố Ngô Quyền phường Long Bình thành phố Đà Nẵng 14902','043642678844','2026-01-01 09:00:00'),
(140,'Kim Mai Nguyễn','0922388090','khach140@gmail.com','59 Khóm 60 Nguyễn Thị Minh Khai, Phường An Bình, TP. Hồ Chí Minh','042154544899','2026-01-01 09:00:00'),
(141,'Nhật Mai Lê','0947135391','khach141@gmail.com','Số 178 Hẻm 56 Đường Tôn Đức Thắng, Xã Diên Hồng, Sơn La','091554811020','2026-01-01 09:00:00'),
(142,'Quý ông Quang Hoàng','0954769200','khach142@gmail.com','1/25/362 Đường Nguyễn Chí Thanh phường Hoàng Mai tỉnh Quảng Ngãi 54385','015103807155','2026-01-01 09:00:00'),
(143,'Hưng Dương','0945159040','khach143@gmail.com','9/38 Khóm 44 Đường Trần Hưng Đạo phường An Khê Thành phố Hải Phòng 94467','026784095277','2026-01-01 09:00:00'),
(144,'Bảo Bùi','0969302158','khach144@gmail.com','33 đường Lê Văn Việt Xã An Bình Tỉnh Quảng Ngãi','030895890631','2026-01-01 09:00:00'),
(145,'Hà Mai Nguyễn','0967403166','khach145@gmail.com','9/63 Ngõ 97 Phố Huỳnh Tấn Phát, Phường Tuy Phước Đông, Tỉnh Điện Biên','080857704655','2026-01-01 09:00:00'),
(146,'Vi Đặng','0925015458','khach146@gmail.com','8/34 phố 69 xã Hòa Bình Quảng Ngãi 23984','081110382761','2026-01-01 09:00:00'),
(147,'Dũng Trần','0930005727','khach147@gmail.com','17/162 Đường 27, Phường Bình Thuận, Hưng Yên','019841976666','2026-01-01 09:00:00'),
(148,'Hồng Trần','0959555330','khach148@gmail.com','7 Phố số 4 xã Đông Hải Thành phố Đà Nẵng','079138684919','2026-01-01 09:00:00'),
(149,'Quang Phú Nguyễn','0929876811','khach149@gmail.com','Số 2/73 Phố số 95 phường An Phú TP. Hải Phòng','084693269304','2026-01-01 09:00:00'),
(150,'Bác Minh Đặng','0915614174','khach150@gmail.com','Số 8/96/485 Hẻm 63 đường Nguyễn Văn Linh Phường Đông Hải tỉnh Tây Ninh 45410','065236843584','2026-01-01 09:00:00'),
(151,'Phương Trần','0915354599','khach151@gmail.com','Số 7 Phạm Hùng phường An Hải Thành phố Cần Thơ','049491541578','2026-01-01 09:00:00'),
(152,'Bà Nhật Bùi','0943491314','khach152@gmail.com','506 Khóm 24 Phố Bà Triệu phường An Hải Cao Bằng 24817','055325567963','2026-01-01 09:00:00'),
(153,'Minh Văn Mai','0957469942','khach153@gmail.com','95/288 Phan Văn Trị xã Dương Minh Châu TP. Đà Nẵng 14654','095210373808','2026-01-01 09:00:00'),
(154,'Bác Thành Dương','0993303777','khach154@gmail.com','8 phố số 16 Xã Hòa Thành Tỉnh Tây Ninh','081536344399','2026-01-01 09:00:00'),
(155,'Cô Lan Vũ','0931810617','khach155@gmail.com','55/993 Khu 22 Võ Văn Kiệt Phường Hoàng Mai Tuyên Quang','029354194771','2026-01-01 09:00:00'),
(156,'Lâm Quang Dương','0913326769','khach156@gmail.com','Số 5 phố Lê Văn Sỹ xã Bình Minh thành phố Đà Nẵng','032542697755','2026-01-01 09:00:00'),
(157,'Ánh Đặng','0954585178','khach157@gmail.com','Số 76/225 phố số 30 Phường Hoàng Mai TP. Đà Nẵng 34903','032890880074','2026-01-01 09:00:00'),
(158,'Trung Phú Nguyễn','0999913412','khach158@gmail.com','Số 233 Hai Bà Trưng, Phường Hòa Bình, Bắc Ninh','062961393416','2026-01-01 09:00:00'),
(159,'Thảo Đặng','0931367172','khach159@gmail.com','Số 2/95 Khu 17 Nguyễn Chí Thanh xã An Nhơn thành phố Hải Phòng','041386480450','2026-01-01 09:00:00'),
(160,'Minh Bùi','0961343880','khach160@gmail.com','Số 1/58 Đường Cách Mạng Tháng Tám, phường An Hải, Thành phố Hải Phòng','099216066793','2026-01-01 09:00:00'),
(161,'Chị Chi Phạm','0939854548','khach161@gmail.com','41/590 Đường Huỳnh Tấn Phát phường Dương Minh Châu Thành phố Đà Nẵng 04642','014605399561','2026-01-01 09:00:00'),
(162,'Lan Vũ','0971780854','khach162@gmail.com','7 Khóm 76 Phố Cách Mạng Tháng Tám, Xã Tân Phú Đông, Hà Tĩnh','035976803188','2026-01-01 09:00:00'),
(163,'Chị Dương Phạm','0940547349','khach163@gmail.com','22/622 Hẻm 26 đường Trần Hưng Đạo Xã An Hải Thành phố Huế 59886','054427696198','2026-01-01 09:00:00'),
(164,'Bà Hà Bùi','0998588154','khach164@gmail.com','720 Khu 89 Nguyễn Đình Chiểu Xã Bình Thuận Khánh Hòa','038125409494','2026-01-01 09:00:00'),
(165,'Hải Đặng','0954058573','khach165@gmail.com','Số 7/64/228 đường số 5 Phường Hòa Bình Thành phố Hải Phòng','034527849588','2026-01-01 09:00:00'),
(166,'Hải Mai Bảo Nguyễn','0947463522','khach166@gmail.com','Số 2/54/222 Khóm 62 Đường Phan Chu Trinh xã An Bình Thành phố Hà Nội 82676','045174539964','2026-01-01 09:00:00'),
(167,'Hoàng Vũ','0978371272','khach167@gmail.com','49/807 Khóm 11 Đinh Tiên Hoàng Xã An Hải thành phố Hà Nội','054788785773','2026-01-01 09:00:00'),
(168,'Quý ông Khoa Trần','0981969657','khach168@gmail.com','Số 50/964 Khu 75 Đường Xô Viết Nghệ Tĩnh, phường An Hải, Thái Nguyên','061829627019','2026-01-01 09:00:00'),
(169,'Châu Mai Bùi','0925480907','khach169@gmail.com','Số 1 Khóm 33 Bà Triệu Phường Hòa Thành Thành phố Hồ Chí Minh','052129635852','2026-01-01 09:00:00'),
(170,'Vũ Xuân Trần','0987925434','khach170@gmail.com','Số 67 Khu 23 Lê Duẩn, phường Hoàng Mai, Tỉnh Phú Thọ','043291735734','2026-01-01 09:00:00'),
(171,'Chi Lê','0924549543','khach171@gmail.com','9 Hẻm 45 Đường số 1 phường An Nhơn Thái Nguyên 32440','043141078352','2026-01-01 09:00:00'),
(172,'Hải Bảo Nguyễn','0956397338','khach172@gmail.com','66 Ngõ 95 Đường Nguyễn Văn Linh, xã Dương Minh Châu, Quảng Ninh','086566609283','2026-01-01 09:00:00'),
(173,'Cô Hạnh Dương','0991363974','khach173@gmail.com','11/372 Trần Não Phường Hòa Bình TP. Đà Nẵng','050568574364','2026-01-01 09:00:00'),
(174,'Quang Đức Dương','0961700055','khach174@gmail.com','339 Ngõ 22 đường Alexandre de Rhodes Phường Bình Thuận Thành phố Đà Nẵng','075224173718','2026-01-01 09:00:00'),
(175,'Bác Hưng Vũ','0944188276','khach175@gmail.com','8/24 Khóm 71 Đường Lê Duẩn xã An Hải Thành phố Đà Nẵng 02134','083304095531','2026-01-01 09:00:00'),
(176,'Nam Nguyễn','0968526649','khach176@gmail.com','Số 496 Khu 68 Đường Lý Thường Kiệt, Phường Dương Minh Châu, Thành phố Huế','015861052404','2026-01-01 09:00:00'),
(177,'Nhật Đặng','0982269803','khach177@gmail.com','5/82/675 Nam Kỳ Khởi Nghĩa, Phường Bình Minh, TP. Hải Phòng','010658260221','2026-01-01 09:00:00'),
(178,'Tú Tấn Hoàng','0936445607','khach178@gmail.com','3 phố Nguyễn Đình Chiểu, phường Dương Minh Châu, Quảng Trị','097872482077','2026-01-01 09:00:00'),
(179,'Dương Đặng','0919391725','khach179@gmail.com','6/17/977 Đường số 80 Phường An Bình Thành phố Đà Nẵng','056563102056','2026-01-01 09:00:00'),
(180,'Lâm Quang Lê','0993638503','khach180@gmail.com','38 đường Phạm Hùng, Xã An Phú, tỉnh Khánh Hòa','095454549587','2026-01-01 09:00:00'),
(181,'Quý cô Kim Lê','0926726926','khach181@gmail.com','9/72/397 đường Lê Đức Thọ Phường Long Bình tỉnh Lạng Sơn','050812306873','2026-01-01 09:00:00'),
(182,'Quý ông Hoàng Bùi','0951511484','khach182@gmail.com','26 Phố 52 phường Hoàng Mai Thành phố Đà Nẵng','048644518647','2026-01-01 09:00:00'),
(183,'Quý cô Lan Lê','0953779528','khach183@gmail.com','Số 372 Khu 45 Hùng Vương Xã Tân An Ninh Bình 90371','095538508549','2026-01-01 09:00:00'),
(184,'Quý cô Mai Đặng','0949682169','khach184@gmail.com','6/59 Ngõ 12 phố Phạm Thế Hiển Phường An Bình TP. Hà Nội','061848621833','2026-01-01 09:00:00'),
(185,'Nhật Đặng','0935748341','khach185@gmail.com','Số 5/64/749 Khóm 22 Nguyễn Tất Thành Xã Tuy Phước Đông TP. Hà Nội 23237','080236674237','2026-01-01 09:00:00'),
(186,'Huy Nguyễn','0960888017','khach186@gmail.com','1 Khu 51 Đồng Khởi xã Tuy Phước Đông thành phố Huế 32767','063813962536','2026-01-01 09:00:00'),
(187,'An Đức Dương','0933357554','khach187@gmail.com','6 Phạm Văn Đồng xã Diên Hồng tỉnh Lào Cai','096903303363','2026-01-01 09:00:00'),
(188,'Hà Đức Vũ','0950392808','khach188@gmail.com','Số 9/72 Khóm 50 Phố số 3 Phường Diên Hồng Đắk Lắk','088711072118','2026-01-01 09:00:00'),
(189,'Vân Trần','0910054484','khach189@gmail.com','5/45/690 Hòa Bình xã Long Bình Thành phố Hải Phòng 80603','061688343096','2026-01-01 09:00:00'),
(190,'Anh Dũng Đặng','0938210242','khach190@gmail.com','Số 599 Khóm 75 Nguyễn Du, Xã Long Bình, Lạng Sơn','048408071259','2026-01-01 09:00:00'),
(191,'Ngọc Trần','0987844239','khach191@gmail.com','Số 80/399 Khóm 91 Phan Văn Trị Xã Dương Minh Châu Tuyên Quang','065943702118','2026-01-01 09:00:00'),
(192,'An Thế Hoàng','0953251559','khach192@gmail.com','4/28 Cộng Hòa Phường An Phú TP. Hà Nội 63203','087802984810','2026-01-01 09:00:00'),
(193,'Trọng Mai Bảo Lê','0969345683','khach193@gmail.com','1/82 Pasteur, xã Long Bình, tỉnh Vĩnh Long','069574364121','2026-01-01 09:00:00'),
(194,'Bác Tú Vũ','0978608612','khach194@gmail.com','Số 6/75 Ngõ 69 phố số 5, Phường Long Bình, tỉnh Hưng Yên','096329460134','2026-01-01 09:00:00'),
(195,'Hạnh Đức Dương','0932775593','khach195@gmail.com','1/13 Phố số 6 xã An Nhơn Lạng Sơn 18186','070952266893','2026-01-01 09:00:00'),
(196,'Anh Trọng Dương','0948089166','khach196@gmail.com','1/90 Ngõ 51 Đường 15 xã Tuy Phước Đông thành phố Hải Phòng','094191048514','2026-01-01 09:00:00'),
(197,'Lâm Trí Hoàng','0994951883','khach197@gmail.com','5/36 Khóm 13 đường Phan Văn Trị phường Hoàng Mai Hà Tĩnh 07037','075812807629','2026-01-01 09:00:00'),
(198,'Trọng Quang Nguyễn','0922534217','khach198@gmail.com','Số 9 Khóm 51 Đường số 5, Phường Tân Phú Đông, Thành phố Hà Nội','089459905654','2026-01-01 09:00:00'),
(199,'Quý cô Chi Vũ','0951663795','khach199@gmail.com','Số 5/88/242 Phố số 71 xã Đông Hòa TP. Đà Nẵng','040822408848','2026-01-01 09:00:00'),
(200,'Khoa Trần','0936726767','khach200@gmail.com','Số 768 Phố Pasteur xã Hòa Thành Thành phố Huế 65870','038966040317','2026-01-01 09:00:00'),
(201,'Lan Phạm','0916202700','khach201@gmail.com','Số 5/96/660 Lê Đức Thọ, Phường An Hải, tỉnh Khánh Hòa','028126226563','2026-01-01 09:00:00'),
(202,'Bà An Dương','0992043803','khach202@gmail.com','Số 9 Hẻm 51 Lê Văn Sỹ xã Diên Hồng tỉnh Hưng Yên 31070','041610173760','2026-01-01 09:00:00'),
(203,'Lâm Vũ','0965625330','khach203@gmail.com','Số 1/88/875 Phố 54, Phường Bình Thuận, Tỉnh Lâm Đồng','019588999385','2026-01-01 09:00:00'),
(204,'Linh Dương','0936096655','khach204@gmail.com','2/20/778 Khóm 77 đường số 6, Xã Đông Hòa, thành phố Cần Thơ','090718121922','2026-01-01 09:00:00'),
(205,'Hương Hoàng','0976354180','khach205@gmail.com','Số 64/178 Khóm 96 Nguyễn Chí Thanh Xã Tuy Phước Đông thành phố Hải Phòng','099512293741','2026-01-01 09:00:00'),
(206,'Ông Châu Dương','0929806690','khach206@gmail.com','Số 39 Khu 83 Võ Văn Tần, Xã Tuy Phước Đông, Quảng Ngãi','061361976301','2026-01-01 09:00:00'),
(207,'Mai Nguyễn','0910744212','khach207@gmail.com','Số 9/17/911 Lý Chính Thắng phường An Phú Thành phố Hồ Chí Minh 08157','093838328947','2026-01-01 09:00:00'),
(208,'Kim Vũ','0967062156','khach208@gmail.com','22/441 phố số 2 Phường Dương Minh Châu Hưng Yên 34068','023935822550','2026-01-01 09:00:00'),
(209,'Chị Kim Vũ','0979519112','khach209@gmail.com','3/23 phố Trần Quang Khải Phường Đông Hải thành phố Hải Phòng','038288856883','2026-01-01 09:00:00'),
(210,'Hạnh Bảo Dương','0984813739','khach210@gmail.com','Số 9/50/397 Bạch Đằng phường Hòa Thành Thành phố Cần Thơ 52297','069153921577','2026-01-01 09:00:00'),
(211,'Thành Đức Vũ','0971265269','khach211@gmail.com','Số 2/48/242 đường Thống Nhất xã Tân Phú Đông TP. Hà Nội 17697','041230307805','2026-01-01 09:00:00'),
(212,'Quý cô Ngọc Dương','0972363359','khach212@gmail.com','Số 36 Lê Thánh Tôn Xã Đông Hải tỉnh Quảng Ngãi 10180','027960514523','2026-01-01 09:00:00'),
(213,'Bảo Mai Phạm','0985017682','khach213@gmail.com','3/84 Đường Lê Thánh Tôn, Xã Đông Hòa, Tây Ninh','095670298515','2026-01-01 09:00:00'),
(214,'Quang Phạm','0969401199','khach214@gmail.com','705 Lê Đức Thọ Phường Tân An TP. Hồ Chí Minh','086440696084','2026-01-01 09:00:00'),
(215,'Lâm Mai','0977750178','khach215@gmail.com','Số 6/27/982 Đường Nguyễn Du Xã An Khê Tỉnh Đồng Tháp 65867','088975106572','2026-01-01 09:00:00'),
(216,'Xuân Trần','0983534128','khach216@gmail.com','2/53/660 đường số 4 Phường An Khê Tuyên Quang','064991816852','2026-01-01 09:00:00'),
(217,'Chị Xuân Đặng','0973709724','khach217@gmail.com','33 Hẻm 64 Phố 68 Phường An Hải Điện Biên 32205','067270894498','2026-01-01 09:00:00'),
(218,'Cô Ngọc Nguyễn','0943183955','khach218@gmail.com','Số 5/46/612 phố số 8 Phường Dương Minh Châu tỉnh Ninh Bình','067378304807','2026-01-01 09:00:00'),
(219,'Cô Thành Trần','0979967676','khach219@gmail.com','19 đường 81, Phường Hòa Bình, tỉnh Gia Lai','091397760792','2026-01-01 09:00:00'),
(220,'Vân Mai','0942111036','khach220@gmail.com','4/48/324 Ngõ 49 Tôn Đức Thắng xã An Phú Thành phố Hà Nội 92270','072772966010','2026-01-01 09:00:00'),
(221,'Hưng Đức Mai','0920399639','khach221@gmail.com','Số 48/184 Khóm 98 Đồng Khởi Xã Tân Phú Đông TP. Hải Phòng','045572309605','2026-01-01 09:00:00'),
(222,'Thảo Bùi','0946468984','khach222@gmail.com','24 Hẻm 59 Võ Văn Tần, xã An Nhơn, thành phố Hồ Chí Minh','046351785565','2026-01-01 09:00:00'),
(223,'Hồng Phạm','0982498004','khach223@gmail.com','59 Khóm 66 Huỳnh Văn Bánh, Xã Bình Thuận, thành phố Hà Nội','052443285529','2026-01-01 09:00:00'),
(224,'Anh Thế Phạm','0930244148','khach224@gmail.com','Số 8/98/647 Khu 76 Phố Phạm Văn Đồng, Phường Tân Phú Đông, Thành phố Hồ Chí Minh','020248578017','2026-01-01 09:00:00'),
(225,'Bác Tú Hoàng','0930509175','khach225@gmail.com','878 Khu 85 Đường số 9 Xã An Nhơn Sơn La 63150','039511281012','2026-01-01 09:00:00'),
(226,'Ông Tú Hoàng','0965682626','khach226@gmail.com','34/957 Ngõ 84 Đinh Tiên Hoàng Phường Diên Hồng Quảng Trị 30979','037168965204','2026-01-01 09:00:00'),
(227,'Bảo Dương','0982828034','khach227@gmail.com','Số 3/22/699 Đường Đinh Tiên Hoàng Xã Long Bình tỉnh Cao Bằng 34318','062455281184','2026-01-01 09:00:00'),
(228,'Quý ông Hưng Bùi','0918357162','khach228@gmail.com','Số 8/92 Khóm 57 Phố Phạm Văn Đồng, Xã Long Bình, Thành phố Hồ Chí Minh','069546434187','2026-01-01 09:00:00'),
(229,'Nhật Tấn Mai','0966390708','khach229@gmail.com','Số 8/95/665 phố 61 phường Tân An Nghệ An 45488','036994310083','2026-01-01 09:00:00'),
(230,'Phương Hữu Lê','0988393811','khach230@gmail.com','Số 50/833 Phố 30 Tháng 4, Phường Tuy Phước Đông, tỉnh Vĩnh Long','059926561919','2026-01-01 09:00:00'),
(231,'Cô Nhật Lê','0987267850','khach231@gmail.com','Số 4 Ngõ 83 Nguyễn Văn Cừ, xã Bình Thuận, Tuyên Quang','099120972273','2026-01-01 09:00:00'),
(232,'Trọng Trần','0910791358','khach232@gmail.com','Số 6 Lê Thánh Tôn, phường Hòa Bình, Tỉnh Tây Ninh','058612153089','2026-01-01 09:00:00'),
(233,'Châu Xuân Bùi','0962343121','khach233@gmail.com','8 phố số 6 Phường Tuy Phước Đông Tỉnh Đồng Nai','055420632895','2026-01-01 09:00:00'),
(234,'Quý ông Nhiên Phạm','0983300637','khach234@gmail.com','9/81 Ngõ 99 Đường số 11 xã An Nhơn Ninh Bình','063677909930','2026-01-01 09:00:00'),
(235,'Bác Quang Hoàng','0975529051','khach235@gmail.com','776 phố 43 phường Đông Hải Lai Châu','087336801619','2026-01-01 09:00:00'),
(236,'Hoàng Hữu Vũ','0968496914','khach236@gmail.com','10 Khu 14 Đường Đồng Khởi, xã Tuy Phước Đông, Thành phố Hà Nội','038393062061','2026-01-01 09:00:00'),
(237,'Cô An Bùi','0962191530','khach237@gmail.com','Số 4 Tôn Đức Thắng Xã Tân An An Giang','072131165166','2026-01-01 09:00:00'),
(238,'Bảo Nguyễn','0964266464','khach238@gmail.com','78 Đường số 89 phường Bình Minh thành phố Hà Nội 25739','053818197581','2026-01-01 09:00:00'),
(239,'Hải Trí Mai','0927129912','khach239@gmail.com','41 Hoàng Diệu, Xã Bình Minh, Tỉnh Sơn La','031601856351','2026-01-01 09:00:00'),
(240,'Nhiên Đặng','0913619375','khach240@gmail.com','Số 5 Đường Nguyễn Du phường An Khê Thành phố Hải Phòng 56683','089673510887','2026-01-01 09:00:00'),
(241,'Bà Ánh Nguyễn','0985751409','khach241@gmail.com','Số 265 Đường Trần Quang Khải, Phường Tân Phú Đông, thành phố Cần Thơ','060735540030','2026-01-01 09:00:00'),
(242,'Minh Mai Bảo Bùi','0921267237','khach242@gmail.com','Số 2/49/626 phố Nguyễn Chí Thanh xã Dương Minh Châu thành phố Hồ Chí Minh 67984','094129100607','2026-01-01 09:00:00'),
(243,'Cô Thành Vũ','0928213276','khach243@gmail.com','Số 5 Khóm 54 Tôn Đức Thắng, Phường An Bình, thành phố Cần Thơ','092560219456','2026-01-01 09:00:00'),
(244,'Quý cô Vân Vũ','0916749089','khach244@gmail.com','8/37 Khóm 73 Phố Trần Quốc Toản phường Bình Minh Cà Mau 03129','069295130056','2026-01-01 09:00:00'),
(245,'Quý cô Ngọc Mai','0953936531','khach245@gmail.com','Số 3/77/301 Xô Viết Nghệ Tĩnh, Xã Đông Hải, Thành phố Đà Nẵng','043507059676','2026-01-01 09:00:00'),
(246,'Bà Mai Hoàng','0953868501','khach246@gmail.com','914 Lý Tự Trọng Xã An Nhơn Quảng Trị','037588229686','2026-01-01 09:00:00'),
(247,'Chị Phương Phạm','0960885459','khach247@gmail.com','Số 3/15 đường Huỳnh Văn Bánh phường Hòa Bình Thái Nguyên 85708','053917364173','2026-01-01 09:00:00'),
(248,'Quý cô Ánh Bùi','0966581473','khach248@gmail.com','4/78/480 Phố Lý Chính Thắng, phường Bình Thuận, TP. Hồ Chí Minh','045907464398','2026-01-01 09:00:00'),
(249,'Chị Nhật Mai','0920993268','khach249@gmail.com','Số 64/813 Ngõ 78 Lê Quang Định xã Tuy Phước Đông thành phố Hồ Chí Minh 83226','042996478772','2026-01-01 09:00:00'),
(250,'Chi Bùi','0982399599','khach250@gmail.com','8 Ngõ 78 Phố số 66, Phường Long Bình, Thái Nguyên','070120812641','2026-01-01 09:00:00'),
(251,'Trọng Hải Vũ','0940094589','khach251@gmail.com','Số 6/59/264 Khu 81 Lê Lai, Xã An Hải, Tỉnh Ninh Bình','016475767056','2026-01-01 09:00:00'),
(252,'Bà Nhật Đặng','0997477029','khach252@gmail.com','Số 348 Phố Phạm Văn Đồng, phường Long Bình, Thành phố Hải Phòng','093173678414','2026-01-01 09:00:00'),
(253,'Cô Bảo Phạm','0914164775','khach253@gmail.com','Số 85 Đinh Bộ Lĩnh Xã Tân Phú Đông TP. Hồ Chí Minh','015909851739','2026-01-01 09:00:00'),
(254,'Hưng Dương','0912735359','khach254@gmail.com','Số 7/19/905 Đường số 4 Phường An Bình Lâm Đồng 42436','041314061901','2026-01-01 09:00:00'),
(255,'Dương Lê','0942016960','khach255@gmail.com','Số 221 Hai Bà Trưng Phường An Bình TP. Huế 82588','089263619298','2026-01-01 09:00:00'),
(256,'Tú Hoàng','0999853245','khach256@gmail.com','545 Hẻm 61 Phạm Ngũ Lão Xã An Khê TP. Cần Thơ 67749','026608482316','2026-01-01 09:00:00'),
(257,'Quý cô Dương Trần','0939254705','khach257@gmail.com','484 Khóm 39 Phố Thống Nhất, phường Bình Thuận, Nghệ An','024705557720','2026-01-01 09:00:00'),
(258,'Quý cô Hà Phạm','0944392446','khach258@gmail.com','Số 787 đường số 46 phường Diên Hồng thành phố Đà Nẵng 97492','069851044796','2026-01-01 09:00:00'),
(259,'Dương Bùi','0991321540','khach259@gmail.com','68/158 Khu 54 Phạm Văn Đồng xã Long Bình tỉnh Khánh Hòa','057280162221','2026-01-01 09:00:00'),
(260,'Bà Vân Vũ','0925372341','khach260@gmail.com','94 Ngõ 79 đường số 3, Xã Tuy Phước Đông, TP. Cần Thơ','087903079055','2026-01-01 09:00:00'),
(261,'Nhật Tấn Vũ','0924508768','khach261@gmail.com','38/145 Kinh Dương Vương phường Diên Hồng thành phố Huế 04070','030433975497','2026-01-01 09:00:00'),
(262,'Bảo Mai Bảo Dương','0951870192','khach262@gmail.com','22 Khóm 20 đường số 4 xã An Hải TP. Cần Thơ 01953','084127571992','2026-01-01 09:00:00'),
(263,'Cô Hương Nguyễn','0960372847','khach263@gmail.com','86 Khu 27 Phố số 4 Phường An Phú Thành phố Đà Nẵng','083827296111','2026-01-01 09:00:00'),
(264,'Phương Mai Bảo Nguyễn','0936619372','khach264@gmail.com','Số 129 Khóm 40 phố 31 phường Hòa Bình thành phố Đà Nẵng 98673','060867741192','2026-01-01 09:00:00'),
(265,'An Bảo Hoàng','0994187049','khach265@gmail.com','Số 7/21/717 Hẻm 82 3 Tháng 2 phường Hòa Thành Điện Biên','019735760237','2026-01-01 09:00:00'),
(266,'Cô Yến Lê','0950477742','khach266@gmail.com','8 đường Thống Nhất, xã An Khê, Tỉnh Vĩnh Long','041209415691','2026-01-01 09:00:00'),
(267,'Thành Hoàng Nguyễn','0926247735','khach267@gmail.com','39/587 Ngõ 56 Phố số 1 Xã Hoàng Mai tỉnh Hà Tĩnh','097744687060','2026-01-01 09:00:00'),
(268,'Chị Hải Mai','0915512205','khach268@gmail.com','253 Phố số 3, phường An Khê, tỉnh Hưng Yên','082940348305','2026-01-01 09:00:00'),
(269,'Quý cô Yến Đặng','0967495923','khach269@gmail.com','Số 76/747 đường Trần Quang Khải Xã An Hải Cà Mau 01313','054672030854','2026-01-01 09:00:00'),
(270,'Kim Lê','0919255216','khach270@gmail.com','9 Phố Quang Trung, Xã An Nhơn, Lào Cai','094497897455','2026-01-01 09:00:00'),
(271,'Tùng Hoàng Lê','0955799273','khach271@gmail.com','Số 2/28/847 Ngõ 10 Phố số 3 xã Hòa Bình thành phố Hà Nội','074795294275','2026-01-01 09:00:00'),
(272,'Nhiên Đặng','0975793759','khach272@gmail.com','Số 355 Phố Lê Quang Định phường Hòa Bình Tỉnh Tuyên Quang','011551034639','2026-01-01 09:00:00'),
(273,'Quý cô Lan Bùi','0958612055','khach273@gmail.com','Số 26 Hẻm 11 Phạm Thế Hiển, Xã Bình Thuận, tỉnh Lai Châu','023565492204','2026-01-01 09:00:00'),
(274,'Ông Nhiên Nguyễn','0971705170','khach274@gmail.com','25 Ngõ 70 Đường Hòa Bình xã An Phú TP. Cần Thơ','091989817696','2026-01-01 09:00:00'),
(275,'Yến Mai','0933640702','khach275@gmail.com','Số 5/97 Võ Văn Tần phường Bình Minh Thành phố Hải Phòng 17759','029567600762','2026-01-01 09:00:00'),
(276,'Bà Thành Nguyễn','0946249845','khach276@gmail.com','3 Đường số 42, xã An Nhơn, TP. Cần Thơ','076798423334','2026-01-01 09:00:00'),
(277,'Phúc Hoàng','0982232344','khach277@gmail.com','Số 21/443 Ngõ 72 đường số 6 Phường Bình Minh Thành phố Đà Nẵng 87486','088967797300','2026-01-01 09:00:00'),
(278,'Lâm Hữu Dương','0968461818','khach278@gmail.com','Số 7/42/577 Đường 30 Tháng 4 xã Đông Hòa Thành phố Cần Thơ','071599154414','2026-01-01 09:00:00'),
(279,'Bảo Phạm','0953258988','khach279@gmail.com','5/59/112 phố Phạm Hùng Xã Hòa Thành thành phố Hồ Chí Minh','085388187517','2026-01-01 09:00:00'),
(280,'Ngọc Dương','0921631697','khach280@gmail.com','65/202 Ngõ 96 Đường Lý Chính Thắng phường Hòa Thành Điện Biên 67477','041991990632','2026-01-01 09:00:00'),
(281,'Khoa Tấn Mai','0942730796','khach281@gmail.com','54 Khu 18 Đường Lê Quang Định, xã Đông Hải, tỉnh Quảng Ngãi','045584044963','2026-01-01 09:00:00'),
(282,'Anh Vũ Nguyễn','0991917334','khach282@gmail.com','Số 632 Nguyễn Văn Cừ Phường Bình Minh TP. Hải Phòng 49181','069711871397','2026-01-01 09:00:00'),
(283,'Lâm Lê','0955150390','khach283@gmail.com','4/72 Tôn Đức Thắng xã Diên Hồng thành phố Hồ Chí Minh','095506936666','2026-01-01 09:00:00'),
(284,'Hưng Vũ','0953622663','khach284@gmail.com','95 Khóm 74 3 Tháng 2 phường An Phú thành phố Đà Nẵng','013630757561','2026-01-01 09:00:00'),
(285,'Quang Hữu Vũ','0938470244','khach285@gmail.com','Số 7 Khu 53 Trần Não, Phường Tân An, Tỉnh Thanh Hóa','033623502759','2026-01-01 09:00:00'),
(286,'Anh Trọng Dương','0944675473','khach286@gmail.com','4/21 Lê Văn Việt phường Đông Hải Lai Châu 95459','055956665975','2026-01-01 09:00:00'),
(287,'Cô Nhật Vũ','0990014570','khach287@gmail.com','Số 569 Lê Đức Thọ xã Đông Hòa Thành phố Đà Nẵng 49033','053400281010','2026-01-01 09:00:00'),
(288,'Châu Hải Trần','0984597009','khach288@gmail.com','8 Đường 99 Xã Dương Minh Châu tỉnh Vĩnh Long','099396641124','2026-01-01 09:00:00'),
(289,'Vi Mai','0935643159','khach289@gmail.com','Số 512 Ngõ 95 Phố Hoàng Văn Thụ Xã Hòa Bình Thành phố Đà Nẵng 96336','011654724287','2026-01-01 09:00:00'),
(290,'Cô Bảo Bùi','0964549859','khach290@gmail.com','Số 74 Ngõ 70 phố Hùng Vương Xã Bình Minh tỉnh Tây Ninh 81029','020359154084','2026-01-01 09:00:00'),
(291,'Ông Minh Nguyễn','0942255732','khach291@gmail.com','6/52/301 Hẻm 85 đường Nguyễn Hữu Cảnh, phường An Hải, Tỉnh Sơn La','072696115913','2026-01-01 09:00:00'),
(292,'Anh Trung Mai','0996691619','khach292@gmail.com','Số 927 Đường Lê Lai phường Tân Phú Đông Vĩnh Long','098611201082','2026-01-01 09:00:00'),
(293,'Dương Dương','0912314351','khach293@gmail.com','7/98/681 Phố số 83 xã Đông Hòa Vĩnh Long','072581223755','2026-01-01 09:00:00'),
(294,'Nhật Xuân Bùi','0939742165','khach294@gmail.com','38 Phạm Ngũ Lão phường Đông Hải thành phố Hải Phòng','021415933049','2026-01-01 09:00:00'),
(295,'Phúc Quang Đặng','0942655866','khach295@gmail.com','Số 4 Hẻm 28 Tự Do Xã An Khê tỉnh Phú Thọ 41268','061842800803','2026-01-01 09:00:00'),
(296,'Bà Khoa Dương','0988055069','khach296@gmail.com','9 Phố 24, xã Đông Hòa, Đắk Lắk','049812921644','2026-01-01 09:00:00'),
(297,'Bà Ngọc Dương','0984285882','khach297@gmail.com','23/320 Đường số 3, xã Đông Hòa, Tỉnh Gia Lai','057608159580','2026-01-01 09:00:00'),
(298,'An Lê','0967110154','khach298@gmail.com','6/77/202 Khu 67 Đinh Bộ Lĩnh phường An Khê TP. Cần Thơ','077469106688','2026-01-01 09:00:00'),
(299,'Quý cô Khoa Lê','0957219209','khach299@gmail.com','Số 6/16/339 Trần Quốc Toản, xã An Phú, thành phố Hải Phòng','080455184454','2026-01-01 09:00:00'),
(300,'Bảo Vũ','0946361787','khach300@gmail.com','Số 937 Ngõ 39 Nguyễn Du xã Đông Hải thành phố Huế 07626','099587205269','2026-01-01 09:00:00'),
(301,'Khoa Nguyễn','0940942292','khach301@gmail.com','8 Ngõ 70 phố Nguyễn Hữu Cảnh, Phường Tuy Phước Đông, Tây Ninh','049369942642','2026-01-01 09:00:00'),
(302,'Mai Lê','0935848226','khach302@gmail.com','71 Khu 64 Phố số 7, Xã Tân An, Lạng Sơn','025874473159','2026-01-01 09:00:00'),
(303,'Nam Nguyễn','0981922443','khach303@gmail.com','5/14 Hẻm 56 Đường 52, xã An Bình, TP. Huế','050228370927','2026-01-01 09:00:00'),
(304,'Mai Mai','0935708194','khach304@gmail.com','Số 4/80 phố Đinh Tiên Hoàng xã Hoàng Mai thành phố Đà Nẵng','098298803134','2026-01-01 09:00:00'),
(305,'Quý cô Dương Lê','0974988034','khach305@gmail.com','Số 75 Trần Hưng Đạo, xã Bình Minh, Thành phố Hà Nội','037893070706','2026-01-01 09:00:00'),
(306,'Cô Hải Phạm','0989133014','khach306@gmail.com','Số 1/68/309 Phố Hòa Bình xã Bình Thuận TP. Hải Phòng','045878017216','2026-01-01 09:00:00'),
(307,'Kim Phú Nguyễn','0947983442','khach307@gmail.com','76/761 Ngõ 94 Phan Văn Trị Phường An Bình tỉnh Lâm Đồng 25452','077740799178','2026-01-01 09:00:00'),
(308,'Quang Đức Dương','0936054020','khach308@gmail.com','Số 35/249 phố Đinh Bộ Lĩnh, Xã Bình Minh, Thành phố Hồ Chí Minh','022994027897','2026-01-01 09:00:00'),
(309,'Huy Bảo Bùi','0958436637','khach309@gmail.com','4/29 Khóm 79 Đường số 9, Xã Bình Minh, Đắk Lắk','047344258191','2026-01-01 09:00:00'),
(310,'Bà Nhật Vũ','0911898961','khach310@gmail.com','Số 1/56 Khóm 66 đường Nam Kỳ Khởi Nghĩa phường An Hải Cao Bằng','032424557359','2026-01-01 09:00:00'),
(311,'Quý cô Vi Vũ','0946817443','khach311@gmail.com','44 phố số 20, Phường An Phú, Quảng Ngãi','078235917419','2026-01-01 09:00:00'),
(312,'Chị Yến Trần','0984270583','khach312@gmail.com','Số 59 Khu 72 Đường Lê Đức Thọ phường Bình Thuận Hà Tĩnh 08176','015158546865','2026-01-01 09:00:00'),
(313,'Hương Hoàng','0926948946','khach313@gmail.com','Số 8/45/698 Hẻm 79 Đường Nguyễn Tất Thành, xã An Phú, Lâm Đồng','047848846217','2026-01-01 09:00:00'),
(314,'Phúc Đức Đặng','0975884623','khach314@gmail.com','3/57/770 phố số 13 Xã Bình Thuận Thành phố Hồ Chí Minh 66216','091908304440','2026-01-01 09:00:00'),
(315,'Thành Nguyễn','0987049595','khach315@gmail.com','1/31 phố 70, phường Bình Thuận, Tỉnh Ninh Bình','023113169872','2026-01-01 09:00:00'),
(316,'Anh Nguyễn','0974251933','khach316@gmail.com','574 Hẻm 47 Đường Nguyễn Đình Chiểu xã Tân An thành phố Hải Phòng 51292','046604011128','2026-01-01 09:00:00'),
(317,'Hoàng Hoàng Hoàng','0934744872','khach317@gmail.com','4/54/521 Ngõ 13 Nguyễn Huệ, Xã An Nhơn, Điện Biên','066465830215','2026-01-01 09:00:00'),
(318,'Khoa Vũ','0974119726','khach318@gmail.com','Số 58/553 Hẻm 57 Thống Nhất phường Dương Minh Châu tỉnh Ninh Bình 54237','016371096600','2026-01-01 09:00:00'),
(319,'Tùng Mai Mai','0918770247','khach319@gmail.com','88 Hẻm 31 đường 11, phường Hòa Thành, thành phố Hải Phòng','024982739959','2026-01-01 09:00:00'),
(320,'Nhật Bảo Vũ','0919943140','khach320@gmail.com','4/84 Ngô Quyền, phường Bình Minh, Bắc Ninh','061628008852','2026-01-01 09:00:00'),
(321,'Thảo Vũ','0917195288','khach321@gmail.com','97/981 đường số 2 xã Hòa Bình TP. Cần Thơ 74754','083775862179','2026-01-01 09:00:00'),
(322,'Thành Đặng','0985543051','khach322@gmail.com','7 30 Tháng 4 Xã An Phú tỉnh Vĩnh Long','029260199682','2026-01-01 09:00:00'),
(323,'Chị Duyên Trần','0943311626','khach323@gmail.com','Số 22 Phố 60 Xã Hòa Thành TP. Đà Nẵng','048191462297','2026-01-01 09:00:00'),
(324,'Bà Yến Mai','0965857931','khach324@gmail.com','717 Khu 26 phố số 14 Phường Dương Minh Châu Lâm Đồng','025699226355','2026-01-01 09:00:00'),
(325,'Khoa Hoàng','0993002706','khach325@gmail.com','Số 25 Phố số 7 Phường Dương Minh Châu Lào Cai','087740086326','2026-01-01 09:00:00'),
(326,'Quý ông Phúc Vũ','0980138498','khach326@gmail.com','7 Đinh Bộ Lĩnh Phường Diên Hồng tỉnh Đồng Tháp 26783','038932894596','2026-01-01 09:00:00'),
(327,'Hương Phạm','0969421007','khach327@gmail.com','Số 2/33/992 Phố Lê Lai, phường An Bình, Thành phố Hồ Chí Minh','058583736219','2026-01-01 09:00:00'),
(328,'Hạnh Tấn Dương','0967556566','khach328@gmail.com','9 Khóm 10 Trần Não phường Đông Hải tỉnh Thái Nguyên 49592','048731924051','2026-01-01 09:00:00'),
(329,'Hà Mai Hoàng','0993352876','khach329@gmail.com','33/184 đường số 93 Phường Hoàng Mai TP. Hà Nội','049710561240','2026-01-01 09:00:00'),
(330,'Lan Hoàng','0923318904','khach330@gmail.com','Số 4 Khu 42 phố số 1, Phường Hoàng Mai, TP. Cần Thơ','017754586204','2026-01-01 09:00:00'),
(331,'Hạnh Bùi','0938323322','khach331@gmail.com','19 Phố Điện Biên Phủ Xã Đông Hòa Thái Nguyên 34190','036771641650','2026-01-01 09:00:00'),
(332,'Cô Hải Lê','0920896797','khach332@gmail.com','509 Ngõ 82 phố số 1 Xã Hòa Thành tỉnh Cà Mau','043809129316','2026-01-01 09:00:00'),
(333,'Quý cô Hạnh Hoàng','0933328859','khach333@gmail.com','Số 74/840 Khóm 42 Phố Đinh Tiên Hoàng, Xã Hòa Bình, tỉnh Hà Tĩnh','030357553274','2026-01-01 09:00:00'),
(334,'Thành Hoàng','0931009452','khach334@gmail.com','Số 11/872 Ngõ 47 phố Lý Chính Thắng Phường Đông Hải Thành phố Hồ Chí Minh 43512','080180600295','2026-01-01 09:00:00'),
(335,'Hưng Hoàng Dương','0970465583','khach335@gmail.com','Số 7 Ngõ 70 phố Trần Bình Trọng, Phường Tuy Phước Đông, Tỉnh Bắc Ninh','010538642403','2026-01-01 09:00:00'),
(336,'Trung Thế Nguyễn','0973070585','khach336@gmail.com','262 Khóm 61 Ngô Quyền Xã An Nhơn Tỉnh Hà Tĩnh 97256','098737599912','2026-01-01 09:00:00'),
(337,'Lâm Dương','0941068214','khach337@gmail.com','5 Hẻm 28 Phố Lý Thường Kiệt, xã Đông Hòa, Quảng Ngãi','047135046782','2026-01-01 09:00:00'),
(338,'Phúc Vũ','0947945817','khach338@gmail.com','26 Hẻm 47 Đường Huỳnh Tấn Phát, Phường An Bình, Đồng Tháp','046859088046','2026-01-01 09:00:00'),
(339,'Cô Hải Trần','0919553585','khach339@gmail.com','82/743 phố số 4 phường An Hải Sơn La','099587512424','2026-01-01 09:00:00'),
(340,'Hưng Đức Hoàng','0945507920','khach340@gmail.com','11/594 Khu 87 Đường Lê Lai, xã An Bình, Đồng Tháp','097350636897','2026-01-01 09:00:00'),
(341,'Phúc Quang Nguyễn','0998742485','khach341@gmail.com','529 Khu 39 Tự Do Phường Tuy Phước Đông Thành phố Hồ Chí Minh 65141','090733281747','2026-01-01 09:00:00'),
(342,'Kim Đức Đặng','0925405014','khach342@gmail.com','9/81 Khu 22 phố Lê Quang Định, phường An Phú, TP. Huế','035556489494','2026-01-01 09:00:00'),
(343,'Anh Trọng Đặng','0996924061','khach343@gmail.com','Số 5 Phố số 10, xã Dương Minh Châu, TP. Cần Thơ','079341387305','2026-01-01 09:00:00'),
(344,'Ngọc Mai','0929090631','khach344@gmail.com','732 Khóm 55 Nguyễn Văn Cừ phường Bình Thuận Tuyên Quang','029385220694','2026-01-01 09:00:00'),
(345,'Bà Hồng Nguyễn','0932269779','khach345@gmail.com','Số 8 đường số 82 Xã Hòa Thành Thanh Hóa','019164035859','2026-01-01 09:00:00'),
(346,'Vi Đặng','0986397676','khach346@gmail.com','Số 68/417 Khóm 55 Đường Võ Văn Tần xã Hoàng Mai TP. Hà Nội','049738923667','2026-01-01 09:00:00'),
(347,'Dương Dương','0926690465','khach347@gmail.com','56/799 Ngõ 85 Phan Đình Phùng Phường Hoàng Mai thành phố Hồ Chí Minh 49044','046571537429','2026-01-01 09:00:00'),
(348,'Anh Minh Phạm','0950814428','khach348@gmail.com','7 2 Tháng 9, Phường Bình Thuận, Khánh Hòa','069839462365','2026-01-01 09:00:00'),
(349,'Vũ Hoàng','0946540265','khach349@gmail.com','63/972 Đường Điện Biên Phủ phường Diên Hồng thành phố Hải Phòng 50475','099532190231','2026-01-01 09:00:00'),
(350,'Cô Hồng Hoàng','0976276072','khach350@gmail.com','95 Khóm 40 Trần Não, phường Tuy Phước Đông, Thành phố Hồ Chí Minh','074679800791','2026-01-01 09:00:00'),
(351,'Quý cô Duyên Vũ','0990267122','khach351@gmail.com','20/314 Đường số 44, xã Dương Minh Châu, Thành phố Cần Thơ','066186373782','2026-01-01 09:00:00'),
(352,'Anh Đức Dương','0953261270','khach352@gmail.com','43/147 đường Võ Thị Sáu xã An Hải TP. Đà Nẵng 17820','015563887247','2026-01-01 09:00:00'),
(353,'Khoa Quang Mai','0913471527','khach353@gmail.com','3/49/181 Phố số 5 Xã Tân Phú Đông Đắk Lắk','087368830491','2026-01-01 09:00:00'),
(354,'Phương Lê','0987201917','khach354@gmail.com','3/50/523 Phố Alexandre de Rhodes, phường Đông Hải, Bắc Ninh','021345805719','2026-01-01 09:00:00'),
(355,'Bác Nhiên Trần','0946173157','khach355@gmail.com','9/77 Phố Hoàng Hoa Thám Phường Bình Minh Cao Bằng 42509','085122275263','2026-01-01 09:00:00'),
(356,'Chị Lan Mai','0933513701','khach356@gmail.com','Số 41 Khóm 57 Đinh Tiên Hoàng Phường Tuy Phước Đông TP. Cần Thơ','083143198431','2026-01-01 09:00:00'),
(357,'Kim Dương','0997444123','khach357@gmail.com','775 Khu 95 Phố số 30 Phường Dương Minh Châu thành phố Cần Thơ','070657233178','2026-01-01 09:00:00'),
(358,'Quý ông Quang Phạm','0934359060','khach358@gmail.com','406 Hẻm 19 Phố số 68, xã Hòa Thành, Lào Cai','066398668350','2026-01-01 09:00:00'),
(359,'Cô Hạnh Phạm','0995199362','khach359@gmail.com','Số 5/72 Khóm 53 Đường số 69, phường Diên Hồng, thành phố Đà Nẵng','084568027936','2026-01-01 09:00:00'),
(360,'Khoa Dương','0973083727','khach360@gmail.com','8/21 Hẻm 10 phố Nguyễn Chí Thanh, phường Hoàng Mai, thành phố Huế','072197970787','2026-01-01 09:00:00'),
(361,'Hải Thị Vũ','0954735895','khach361@gmail.com','4 đường 71 Xã Tuy Phước Đông Điện Biên 63806','054538460431','2026-01-01 09:00:00'),
(362,'Hải Vũ','0924039158','khach362@gmail.com','13 Phan Chu Trinh, phường Bình Thuận, TP. Đà Nẵng','051819550381','2026-01-01 09:00:00'),
(363,'Khoa Dương','0965250068','khach363@gmail.com','793 Phố Hòa Bình xã Đông Hải TP. Đà Nẵng 21664','030454123990','2026-01-01 09:00:00'),
(364,'Hưng Bùi','0948683937','khach364@gmail.com','7/98 Hẻm 52 Phan Xích Long, Phường Tuy Phước Đông, TP. Huế','098632005813','2026-01-01 09:00:00'),
(365,'Anh Khoa Trần','0983832717','khach365@gmail.com','5/36/852 đường số 44, xã Hòa Bình, Thành phố Hải Phòng','094529982328','2026-01-01 09:00:00'),
(366,'Khoa Trí Phạm','0921819185','khach366@gmail.com','Số 3/31 Khóm 72 Đường số 5, xã Dương Minh Châu, Tuyên Quang','014588365604','2026-01-01 09:00:00'),
(367,'Lâm Trí Dương','0953389073','khach367@gmail.com','3 Khu 27 đường Hoàng Văn Thụ, Phường Hoàng Mai, TP. Hải Phòng','050371011200','2026-01-01 09:00:00'),
(368,'Bảo Trần','0964247457','khach368@gmail.com','4/28 phố số 1 phường An Khê TP. Cần Thơ 01263','024929517022','2026-01-01 09:00:00'),
(369,'Trọng Phạm','0910154493','khach369@gmail.com','Số 3/25 Đường số 98, Xã Dương Minh Châu, Đồng Tháp','075985758835','2026-01-01 09:00:00'),
(370,'Bà Ánh Dương','0972005415','khach370@gmail.com','8/65 phố số 3, Phường An Khê, Thành phố Cần Thơ','094682605435','2026-01-01 09:00:00'),
(371,'Hạnh Trí Đặng','0935176902','khach371@gmail.com','Số 41 Đường số 89 xã Hòa Thành Tỉnh Vĩnh Long','062158201193','2026-01-01 09:00:00'),
(372,'Nhiên Dương','0993568503','khach372@gmail.com','Số 7/81/521 Khu 22 Hòa Bình Xã Hòa Bình thành phố Đà Nẵng','076488457631','2026-01-01 09:00:00'),
(373,'Hải Đức Mai','0969329732','khach373@gmail.com','3/13 Khu 97 Phố số 9 xã An Hải thành phố Cần Thơ','073771527524','2026-01-01 09:00:00'),
(374,'Dương Vũ','0945843681','khach374@gmail.com','Số 542 Ngõ 53 đường số 9 xã An Bình Tỉnh Hưng Yên 87553','016318568997','2026-01-01 09:00:00'),
(375,'Thành Phạm','0948658617','khach375@gmail.com','Số 492 Đường 63, Phường Bình Thuận, Thành phố Hồ Chí Minh','080240674381','2026-01-01 09:00:00'),
(376,'Bà Vân Đặng','0975056916','khach376@gmail.com','Số 619 Hẻm 57 Phố Phan Xích Long, Phường Hòa Thành, Tuyên Quang','066849740261','2026-01-01 09:00:00'),
(377,'Bác Bảo Lê','0994560158','khach377@gmail.com','2 Ngõ 33 đường Lê Duẩn Xã Tuy Phước Đông Vĩnh Long 32692','025130998324','2026-01-01 09:00:00'),
(378,'Trung Vũ','0942117961','khach378@gmail.com','Số 1/87/464 Khóm 88 Pasteur, Phường An Nhơn, TP. Đà Nẵng','087958256589','2026-01-01 09:00:00'),
(379,'Chị Duyên Vũ','0983932360','khach379@gmail.com','Số 3/90 Dân Chủ phường Bình Thuận thành phố Hồ Chí Minh 90256','030433665422','2026-01-01 09:00:00'),
(380,'Phương Hữu Bùi','0964759583','khach380@gmail.com','42/688 Quang Trung, Phường Dương Minh Châu, tỉnh Tuyên Quang','011692975437','2026-01-01 09:00:00'),
(381,'Xuân Đặng','0925228493','khach381@gmail.com','52/696 Phố Tự Do Phường Dương Minh Châu Thành phố Hà Nội','021341270488','2026-01-01 09:00:00'),
(382,'Khoa Thế Nguyễn','0996934122','khach382@gmail.com','Số 5/21 Đường số 29 phường Tuy Phước Đông thành phố Đà Nẵng 32238','069226128312','2026-01-01 09:00:00'),
(383,'Chị Thảo Nguyễn','0949172995','khach383@gmail.com','15 Hẻm 17 Đường số 9, Phường Long Bình, TP. Đà Nẵng','029635126623','2026-01-01 09:00:00'),
(384,'Nhiên Nguyễn','0946698468','khach384@gmail.com','Số 4 Phố Nguyễn Đình Chiểu, Xã Bình Minh, Thành phố Cần Thơ','075857429971','2026-01-01 09:00:00'),
(385,'Dũng Phạm','0974759996','khach385@gmail.com','Số 65/895 đường Nguyễn Huệ phường Đông Hải TP. Huế','063996278008','2026-01-01 09:00:00'),
(386,'Kim Hữu Đặng','0971308842','khach386@gmail.com','3 Hòa Bình, phường An Nhơn, thành phố Hải Phòng','070361704064','2026-01-01 09:00:00'),
(387,'Bà Ngọc Đặng','0961484043','khach387@gmail.com','93 phố 28 Xã Đông Hòa thành phố Hồ Chí Minh','080255308128','2026-01-01 09:00:00'),
(388,'Quý ông Minh Mai','0978214937','khach388@gmail.com','4/29/732 Ngõ 14 Phố số 33 xã Đông Hòa TP. Đà Nẵng','034743576792','2026-01-01 09:00:00'),
(389,'Cô Thảo Đặng','0947077298','khach389@gmail.com','Số 5/20 đường số 78 phường An Phú thành phố Đà Nẵng 15866','027174958005','2026-01-01 09:00:00'),
(390,'Bảo Vũ','0978147397','khach390@gmail.com','Số 8/88/500 Đường Dân Chủ, Phường Long Bình, thành phố Cần Thơ','063464938258','2026-01-01 09:00:00'),
(391,'Vi Hoàng','0910344303','khach391@gmail.com','17 đường 60, phường Tân Phú Đông, Thành phố Hải Phòng','044981058292','2026-01-01 09:00:00'),
(392,'Trung Mai','0950071487','khach392@gmail.com','Số 5/76 Phố Tôn Đức Thắng, Xã Hòa Bình, TP. Cần Thơ','046879591310','2026-01-01 09:00:00'),
(393,'Ánh Lê','0998575748','khach393@gmail.com','19 Quang Trung phường Hòa Bình Tỉnh Điện Biên','085722687986','2026-01-01 09:00:00'),
(394,'Bác Quang Nguyễn','0969934576','khach394@gmail.com','68 Khóm 41 phố 64, phường An Bình, Quảng Trị','072259553112','2026-01-01 09:00:00'),
(395,'Cô Xuân Nguyễn','0956321751','khach395@gmail.com','9/84 phố số 6, Xã An Hải, Thành phố Đà Nẵng','078620057604','2026-01-01 09:00:00'),
(396,'Chị Kim Nguyễn','0982937948','khach396@gmail.com','6/16/424 Khu 54 Đường Phan Đình Phùng phường Đông Hải Thành phố Đà Nẵng 14789','052692616814','2026-01-01 09:00:00'),
(397,'Quý ông Quang Mai','0953188224','khach397@gmail.com','99/282 Đường số 2 xã Tân Phú Đông TP. Hà Nội 25574','058588922557','2026-01-01 09:00:00'),
(398,'Linh Vũ','0942051937','khach398@gmail.com','8/54/176 Khóm 10 phố Nguyễn Tất Thành phường An Bình Thành phố Hồ Chí Minh','034848933239','2026-01-01 09:00:00'),
(399,'Hương Lê','0941348220','khach399@gmail.com','3/56/373 Hẻm 75 đường Quang Trung xã Bình Minh TP. Cần Thơ 32992','083511211819','2026-01-01 09:00:00'),
(400,'Hà Trần','0952704903','khach400@gmail.com','Số 71/800 đường 39, Xã Hòa Thành, Thành phố Hồ Chí Minh','062146865930','2026-01-01 09:00:00'),
(401,'Quang Phạm','0961167978','khach401@gmail.com','84 Khu 79 Lý Chính Thắng Xã Tân Phú Đông An Giang','070857232668','2026-01-01 09:00:00'),
(402,'Nhật Trí Vũ','0997512508','khach402@gmail.com','8 Nguyễn Đình Chiểu, phường An Bình, tỉnh Ninh Bình','059812630453','2026-01-01 09:00:00'),
(403,'Quý cô Phương Vũ','0914968688','khach403@gmail.com','350 Khu 78 Alexandre de Rhodes Phường Bình Minh Thành phố Hồ Chí Minh','029631855083','2026-01-01 09:00:00'),
(404,'Nhiên Mai Bảo Hoàng','0989212676','khach404@gmail.com','Số 2/26/624 Hẻm 70 Nguyễn Văn Cừ Phường Tuy Phước Đông Thành phố Hồ Chí Minh 33752','026639331014','2026-01-01 09:00:00'),
(405,'Chị Thảo Phạm','0969096899','khach405@gmail.com','Số 1/52/953 Khu 20 Quang Trung Xã Hoàng Mai TP. Hà Nội','052207765664','2026-01-01 09:00:00'),
(406,'Bác Quang Đặng','0971327848','khach406@gmail.com','Số 40/892 Hẻm 26 3 Tháng 2 phường Long Bình thành phố Hồ Chí Minh','022664735673','2026-01-01 09:00:00'),
(407,'Hạnh Phú Bùi','0929348212','khach407@gmail.com','2/59 phố số 6 Phường Bình Minh thành phố Đà Nẵng 97448','011875718152','2026-01-01 09:00:00'),
(408,'Cô Thảo Hoàng','0930718012','khach408@gmail.com','5 Khu 15 Đường 67, Xã Bình Thuận, Thành phố Cần Thơ','062803066091','2026-01-01 09:00:00'),
(409,'Bà Thảo Vũ','0945570755','khach409@gmail.com','Số 11 Khu 10 Phố số 5 phường An Bình thành phố Đà Nẵng','019604111692','2026-01-01 09:00:00'),
(410,'Nhật Tấn Bùi','0963349308','khach410@gmail.com','Số 46 Hẻm 49 Lê Văn Việt xã An Nhơn TP. Huế','053769219685','2026-01-01 09:00:00'),
(411,'Vân Hoàng','0954099326','khach411@gmail.com','7/35 Khóm 87 Lý Chính Thắng phường An Khê Tỉnh Quảng Ninh 46242','093186237917','2026-01-01 09:00:00'),
(412,'Quang Hoàng Mai','0961003997','khach412@gmail.com','4 Bạch Đằng Phường Diên Hồng TP. Cần Thơ 55674','096672972597','2026-01-01 09:00:00'),
(413,'Cô Hương Vũ','0975491202','khach413@gmail.com','9/39 Phố Đinh Tiên Hoàng Phường An Nhơn Quảng Ninh','050773020489','2026-01-01 09:00:00'),
(414,'Quý cô Xuân Vũ','0992874006','khach414@gmail.com','85/819 Đường Nguyễn Văn Cừ phường An Bình tỉnh Thái Nguyên 26452','079138546365','2026-01-01 09:00:00'),
(415,'Bác Huy Trần','0994712997','khach415@gmail.com','Số 62/346 Ngõ 69 phố số 4, phường An Hải, TP. Đà Nẵng','018352082631','2026-01-01 09:00:00'),
(416,'Châu Xuân Đặng','0940532691','khach416@gmail.com','Số 28/591 phố số 1 xã Hoàng Mai Thành phố Huế 21835','097408570854','2026-01-01 09:00:00'),
(417,'Khoa Đức Vũ','0923212812','khach417@gmail.com','Số 8/71 Khóm 59 phố số 1 xã Bình Minh Thành phố Đà Nẵng 97672','021565973314','2026-01-01 09:00:00'),
(418,'Cô Thảo Bùi','0923489853','khach418@gmail.com','Số 6 Ngõ 31 Đường Lê Lợi phường Đông Hòa tỉnh Lạng Sơn 06418','091855797020','2026-01-01 09:00:00'),
(419,'Quý cô Ngọc Dương','0950193656','khach419@gmail.com','Số 73/324 Trần Phú, Phường An Nhơn, thành phố Cần Thơ','066278632824','2026-01-01 09:00:00'),
(420,'Hạnh Mai Lê','0953536830','khach420@gmail.com','Số 6 phố số 2 Xã Đông Hòa Đắk Lắk','013149382425','2026-01-01 09:00:00'),
(421,'Vân Nguyễn','0958112135','khach421@gmail.com','Số 9/38 Hòa Bình, Phường Hoàng Mai, thành phố Đà Nẵng','017415001254','2026-01-01 09:00:00'),
(422,'Bảo Thị Bùi','0929538047','khach422@gmail.com','7/18/559 Hẻm 55 đường Thống Nhất, Phường An Khê, TP. Huế','057562446417','2026-01-01 09:00:00'),
(423,'Linh Đặng','0965304649','khach423@gmail.com','Số 839 Phố số 9 Phường An Nhơn thành phố Huế','041670335494','2026-01-01 09:00:00'),
(424,'Cô Phương Phạm','0934166826','khach424@gmail.com','2 đường Phạm Hùng phường Bình Minh thành phố Cần Thơ 23874','082832077572','2026-01-01 09:00:00'),
(425,'Bảo Trần','0920598952','khach425@gmail.com','76/904 phố số 5 phường An Khê Thành phố Hải Phòng','031287979290','2026-01-01 09:00:00'),
(426,'Chị Khoa Phạm','0993176117','khach426@gmail.com','8/42 Khóm 53 Trần Phú phường An Khê TP. Đà Nẵng 98156','088510753814','2026-01-01 09:00:00'),
(427,'Hà Bảo Trần','0976795767','khach427@gmail.com','603 Phan Đình Phùng Phường An Khê Cao Bằng 24638','097358589021','2026-01-01 09:00:00'),
(428,'Vân Phạm','0941163805','khach428@gmail.com','4 Đường Nguyễn Thị Minh Khai, Phường Dương Minh Châu, Cao Bằng','084253671484','2026-01-01 09:00:00'),
(429,'Dũng Thế Mai','0944088261','khach429@gmail.com','Số 75 Lý Chính Thắng Phường An Phú Phú Thọ','069784944881','2026-01-01 09:00:00'),
(430,'An Hoàng','0999501846','khach430@gmail.com','Số 3 Đinh Bộ Lĩnh phường Diên Hồng Thành phố Cần Thơ','068374154962','2026-01-01 09:00:00'),
(431,'Cô Yến Hoàng','0972445234','khach431@gmail.com','Số 8/95/570 đường Tự Do, phường Hòa Bình, Tỉnh Đồng Nai','011963968184','2026-01-01 09:00:00'),
(432,'Quang Mai','0983363160','khach432@gmail.com','2 Hẻm 39 phố số 32 phường Tân Phú Đông Thanh Hóa 14070','046827579147','2026-01-01 09:00:00'),
(433,'Trọng Tấn Đặng','0969287967','khach433@gmail.com','Số 8/71/237 Phố 19, phường Bình Minh, TP. Huế','030179308612','2026-01-01 09:00:00'),
(434,'Mai Dương','0950151803','khach434@gmail.com','4 Hẻm 76 phố số 51 Phường Hòa Bình Thành phố Cần Thơ 34550','054730900313','2026-01-01 09:00:00'),
(435,'Phương Nguyễn','0943567615','khach435@gmail.com','Số 2/32/668 Ngõ 57 Phố Nguyễn Chí Thanh, phường An Khê, tỉnh Quảng Trị','091555598254','2026-01-01 09:00:00'),
(436,'Phương Lê','0936738452','khach436@gmail.com','950 Huỳnh Văn Bánh phường Hoàng Mai thành phố Hải Phòng 96504','068424400672','2026-01-01 09:00:00'),
(437,'Vũ Trí Mai','0924314759','khach437@gmail.com','983 Khu 18 Nguyễn Tất Thành xã Đông Hải Tỉnh Cà Mau','059618840705','2026-01-01 09:00:00'),
(438,'Chị Hải Vũ','0986762164','khach438@gmail.com','Số 368 Phan Xích Long phường Bình Thuận thành phố Hồ Chí Minh','040509486794','2026-01-01 09:00:00'),
(439,'Cô Vân Vũ','0949711319','khach439@gmail.com','139 phố Trần Quang Khải, xã Tân An, Cao Bằng','055717199615','2026-01-01 09:00:00'),
(440,'Cô Ngọc Vũ','0912944682','khach440@gmail.com','Số 84/555 Khóm 75 Đường Lý Thường Kiệt, xã Tân Phú Đông, tỉnh Hà Tĩnh','099417001612','2026-01-01 09:00:00'),
(441,'Kim Thị Lê','0946840133','khach441@gmail.com','Số 86/703 Nguyễn Chí Thanh, Phường An Bình, TP. Huế','094524993183','2026-01-01 09:00:00'),
(442,'Bảo Bùi','0916582607','khach442@gmail.com','6/79/528 Đường số 3 phường Bình Minh Tỉnh Bắc Ninh 91562','011707661655','2026-01-01 09:00:00'),
(443,'Tú Trần','0976669607','khach443@gmail.com','44 Phố số 58, xã An Khê, thành phố Hải Phòng','087900122509','2026-01-01 09:00:00'),
(444,'Hải Đức Nguyễn','0940885967','khach444@gmail.com','Số 3/15 Phố số 5, Phường Hoàng Mai, tỉnh Quảng Trị','046932945529','2026-01-01 09:00:00'),
(445,'Nhật Đặng','0957287718','khach445@gmail.com','35 đường số 67 Xã Tân Phú Đông TP. Đà Nẵng','087961067882','2026-01-01 09:00:00'),
(446,'Vũ Hoàng','0935519083','khach446@gmail.com','Số 17/931 Ngõ 72 Phố 27 Phường An Khê thành phố Cần Thơ','038783563240','2026-01-01 09:00:00'),
(447,'Chi Vũ','0998473848','khach447@gmail.com','40/651 Quang Trung xã An Phú TP. Cần Thơ 01040','089369108475','2026-01-01 09:00:00'),
(448,'Quang Hoàng Đặng','0994322033','khach448@gmail.com','323 Khóm 78 đường Thống Nhất, phường Hòa Bình, Quảng Ngãi','097246865585','2026-01-01 09:00:00'),
(449,'Bà Xuân Phạm','0996750368','khach449@gmail.com','Số 9/98 phố Tôn Đức Thắng phường Tân An Thành phố Huế 17015','022773728014','2026-01-01 09:00:00'),
(450,'Quý ông Huy Trần','0969166287','khach450@gmail.com','85/382 Khóm 32 Lê Duẩn phường Bình Minh thành phố Hồ Chí Minh 84478','015431714152','2026-01-01 09:00:00'),
(451,'Hà Trần','0958970845','khach451@gmail.com','Số 8/68 Đường Đinh Bộ Lĩnh, phường Bình Minh, thành phố Đà Nẵng','014722312633','2026-01-01 09:00:00'),
(452,'Chị Thảo Mai','0949609054','khach452@gmail.com','1 Ngõ 50 Phố 33, Phường Dương Minh Châu, Thành phố Hồ Chí Minh','026196779973','2026-01-01 09:00:00'),
(453,'Bác Nhiên Vũ','0965767881','khach453@gmail.com','Số 856 Phố số 59 phường Hoàng Mai Thành phố Hồ Chí Minh 33031','051902601465','2026-01-01 09:00:00'),
(454,'Hà Tấn Phạm','0927738187','khach454@gmail.com','Số 2/93 Phố 60 Phường Long Bình TP. Hà Nội 26653','032315601773','2026-01-01 09:00:00'),
(455,'Nhật Xuân Vũ','0981249799','khach455@gmail.com','Số 532 Hẻm 83 Phố 26, Phường Tuy Phước Đông, Quảng Trị','079492836532','2026-01-01 09:00:00'),
(456,'Hạnh Đức Mai','0932084778','khach456@gmail.com','11 Khu 77 Đinh Tiên Hoàng xã An Khê Thành phố Hồ Chí Minh 36346','074392624015','2026-01-01 09:00:00'),
(457,'Hạnh Dương','0974672520','khach457@gmail.com','64 Khóm 48 đường Hoàng Văn',NULL,'2026-01-01 09:00:00');

-- =====================================================================
-- 5. ROLES (4)
-- =====================================================================
INSERT INTO roles (role_name, description) VALUES
('ADMIN',        'Quản trị viên hệ thống'),
('MANAGER',      'Quản lý khách sạn'),
('RECEPTIONIST', 'Nhân viên lễ tân'),
('CUSTOMER',     'Khách hàng');

-- =====================================================================
-- 6. EMPLOYEES (5) — 1 lễ tân mỗi khách sạn + 1 admin
-- =====================================================================
INSERT INTO employees (hotel_id, full_name, phone, email, position, hire_date, employee_status) VALUES
(1,    'Nguyễn Thị Lễ Tân 1', '+84911111111', 'lt1@hotel.vn',   'RECEPTIONIST', DATE '2024-01-15', 'ACTIVE'),
(2,    'Trần Thị Lễ Tân 2',   '+84911111112', 'lt2@hotel.vn',   'RECEPTIONIST', DATE '2024-03-01', 'ACTIVE'),
(3,    'Lý Quản Lý 3',        '+84911111113', 'ql3@hotel.vn',   'MANAGER',      DATE '2023-06-01', 'ACTIVE'),
(4,    'Phạm Thị Lễ Tân 4',   '+84911111114', 'lt4@hotel.vn',   'RECEPTIONIST', DATE '2024-02-01', 'ACTIVE'),
(NULL, 'Quản Trị Hệ Thống',   '+84911111115', 'admin@hotel.vn', 'ADMIN',        DATE '2023-01-01', 'ACTIVE');

-- =====================================================================
-- 7. ACCOUNTS (8) — customer 1-3 + 5 nhân viên
-- =====================================================================
INSERT INTO accounts (role_id, customer_id, employee_id, username, password_hash, account_status) VALUES
((SELECT role_id FROM roles WHERE role_name='CUSTOMER'     LIMIT 1), 1, NULL, 'cust_1',    '$2b$10$dummyHashCust1',    'ACTIVE'),
((SELECT role_id FROM roles WHERE role_name='CUSTOMER'     LIMIT 1), 2, NULL, 'cust_2',    '$2b$10$dummyHashCust2',    'ACTIVE'),
((SELECT role_id FROM roles WHERE role_name='CUSTOMER'     LIMIT 1), 3, NULL, 'cust_3',    '$2b$10$dummyHashCust3',    'ACTIVE'),
((SELECT role_id FROM roles WHERE role_name='RECEPTIONIST' LIMIT 1), NULL, 1, 'staff_1',   '$2b$10$dummyHashStaff1',   'ACTIVE'),
((SELECT role_id FROM roles WHERE role_name='RECEPTIONIST' LIMIT 1), NULL, 2, 'staff_2',   '$2b$10$dummyHashStaff2',   'ACTIVE'),
((SELECT role_id FROM roles WHERE role_name='MANAGER'      LIMIT 1), NULL, 3, 'mgr_3',     '$2b$10$dummyHashMgr3',     'ACTIVE'),
((SELECT role_id FROM roles WHERE role_name='RECEPTIONIST' LIMIT 1), NULL, 4, 'staff_4',   '$2b$10$dummyHashStaff4',   'ACTIVE'),
((SELECT role_id FROM roles WHERE role_name='ADMIN'        LIMIT 1), NULL, 5, 'admin',     '$2b$10$dummyHashAdmin',    'ACTIVE');

-- =====================================================================
-- 8. SERVICES — per hotel
-- =====================================================================
INSERT INTO services (hotel_id, service_name, description, unit, current_price, service_status) VALUES
(1, 'Giặt là',         'Giặt ủi theo kg',        'kg',    50000, 'ACTIVE'),
(1, 'Buffet sáng',     'Buffet tại nhà hàng',    'suất', 200000, 'ACTIVE'),
(1, 'Nước suối',       'Chai 500ml',             'chai',  15000, 'ACTIVE'),
(2, 'Giặt là',         'Giặt ủi theo kg',        'kg',    55000, 'ACTIVE'),
(2, 'Buffet sáng',     'Buffet sáng quốc tế',    'suất', 250000, 'ACTIVE'),
(3, 'Massage',         'Massage thư giãn 60p',   'lượt', 400000, 'ACTIVE'),
(4, 'Đưa đón sân bay', 'Xe 7 chỗ',               'lượt', 450000, 'ACTIVE'),
(5, 'Giặt là',         'Giặt ủi theo kg',        'kg',    60000, 'ACTIVE');

-- =====================================================================
-- 9. RESERVATIONS MẪU (7 đơn, đủ trạng thái)
--    Dùng customer_id 1-5 từ CSV + room/room_type thật từ CSV
-- =====================================================================

-- SEED 1: COMPLETED (KH1, HN1, room 6 = Deluxe 102, 2 đêm)
DO $$
DECLARE
    v_res BIGINT; v_rr BIGINT;
    v_day_in  DATE := CURRENT_DATE - 10;
    v_day_out DATE := CURRENT_DATE - 8;
    v_buffet BIGINT; v_laundry BIGINT;
BEGIN
    SELECT service_id INTO v_buffet  FROM services WHERE hotel_id=1 AND service_name='Buffet sáng';
    SELECT service_id INTO v_laundry FROM services WHERE hotel_id=1 AND service_name='Giặt là';

    INSERT INTO reservations (hotel_id, customer_id, employee_id, booking_type,
                              booking_date, expected_checkin, expected_checkout, reservation_status)
    VALUES (1, 1, 1, 'INDIVIDUAL', v_day_in - INTERVAL '5 days', v_day_in, v_day_out, 'CONFIRMED')
    RETURNING reservation_id INTO v_res;

    INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count,
                                   nightly_price, checkin_date, checkout_date)
    VALUES (v_res, 2, 6, 2, 900000, v_day_in, v_day_out)
    RETURNING reservation_room_id INTO v_rr;

    INSERT INTO reservation_guests (reservation_room_id, full_name, identity_number, phone, is_representative)
    VALUES (v_rr, 'Bà Nhật Trần', '041339670711', '0928728463', TRUE);

    UPDATE reservations SET reservation_status='CHECKED_IN',
           actual_checkin = v_day_in::timestamp + INTERVAL '14 hours'
     WHERE reservation_id = v_res;

    INSERT INTO room_assignments (reservation_room_id, room_id, assigned_from, assigned_by)
    VALUES (v_rr, 6, v_day_in::timestamp + INTERVAL '14 hours', 1);

    INSERT INTO service_usages (reservation_room_id, service_id, employee_id, quantity, unit_price)
    VALUES (v_rr, v_buffet, 1, 2, 200000),
           (v_rr, v_laundry, 1, 3, 50000);

    INSERT INTO payments (reservation_id, employee_id, amount, payment_method, payment_type, payment_status)
    VALUES (v_res, 1, 1000000, 'CASH', 'DEPOSIT',      'SUCCESS'),
           (v_res, 1, 1350000, 'CARD', 'ROOM_PAYMENT', 'SUCCESS');

    UPDATE reservations SET reservation_status='COMPLETED',
           actual_checkout = v_day_out::timestamp + INTERVAL '11 hours'
     WHERE reservation_id = v_res;
    UPDATE room_assignments SET assigned_to = v_day_out::timestamp + INTERVAL '11 hours'
     WHERE reservation_room_id = v_rr AND assigned_to IS NULL;
    UPDATE reservation_rooms SET room_booking_status='COMPLETED' WHERE reservation_room_id = v_rr;

    RAISE NOTICE 'Seed 1: COMPLETED (res=%, rr=%)', v_res, v_rr;
END $$;

-- SEED 2: CHECKED_IN (KH2, HN1, room 11 = Family 103)
DO $$
DECLARE
    v_res BIGINT; v_rr BIGINT;
    v_day_in  DATE := CURRENT_DATE - 1;
    v_day_out DATE := CURRENT_DATE + 2;
BEGIN
    INSERT INTO reservations (hotel_id, customer_id, employee_id, booking_type,
                              booking_date, expected_checkin, expected_checkout,
                              reservation_status, special_request)
    VALUES (1, 2, 2, 'INDIVIDUAL', v_day_in - INTERVAL '3 days', v_day_in, v_day_out,
            'CONFIRMED', 'Tầng cao, view đẹp')
    RETURNING reservation_id INTO v_res;

    INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count,
                                   nightly_price, checkin_date, checkout_date)
    VALUES (v_res, 3, 11, 3, 1500000, v_day_in, v_day_out)
    RETURNING reservation_room_id INTO v_rr;

    INSERT INTO reservation_guests (reservation_room_id, full_name, identity_number, phone, is_representative)
    VALUES (v_rr, 'Ngọc Nguyễn', '023826600539', '0983197857', TRUE);

    UPDATE reservations SET reservation_status='CHECKED_IN',
           actual_checkin = v_day_in::timestamp + INTERVAL '15 hours'
     WHERE reservation_id = v_res;
    INSERT INTO room_assignments (reservation_room_id, room_id, assigned_from, assigned_by)
    VALUES (v_rr, 11, v_day_in::timestamp + INTERVAL '15 hours', 2);

    INSERT INTO payments (reservation_id, employee_id, amount, payment_method, payment_type, payment_status)
    VALUES (v_res, 2, 1500000, 'CASH', 'DEPOSIT', 'SUCCESS');

    RAISE NOTICE 'Seed 2: CHECKED_IN (res=%, rr=%)', v_res, v_rr;
END $$;

-- SEED 3: CONFIRMED ngày mai (KH3, HN1, room 1 = Standard 101)
DO $$
DECLARE
    v_res BIGINT; v_rr BIGINT;
    v_day_in  DATE := CURRENT_DATE + 1;
    v_day_out DATE := CURRENT_DATE + 3;
BEGIN
    INSERT INTO reservations (hotel_id, customer_id, employee_id, booking_type,
                              expected_checkin, expected_checkout, reservation_status)
    VALUES (1, 3, 1, 'INDIVIDUAL', v_day_in, v_day_out, 'CONFIRMED')
    RETURNING reservation_id INTO v_res;

    INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count,
                                   nightly_price, checkin_date, checkout_date)
    VALUES (v_res, 1, 1, 1, 500000, v_day_in, v_day_out)
    RETURNING reservation_room_id INTO v_rr;

    INSERT INTO reservation_guests (reservation_room_id, full_name, identity_number, phone, is_representative)
    VALUES (v_rr, 'Cô Nhật Phạm', '021734036506', '0966629388', TRUE);

    RAISE NOTICE 'Seed 3: CONFIRMED (res=%, rr=%)', v_res, v_rr;
END $$;

-- SEED 4: GROUP 3 phòng (KH4, HN1)
DO $$
DECLARE
    v_res BIGINT;
    v_day_in  DATE := CURRENT_DATE + 5;
    v_day_out DATE := CURRENT_DATE + 7;
BEGIN
    INSERT INTO reservations (hotel_id, customer_id, employee_id, booking_type,
                              expected_checkin, expected_checkout, reservation_status, special_request)
    VALUES (1, 4, 2, 'GROUP', v_day_in, v_day_out, 'CONFIRMED', 'Đoàn gia đình 8 người')
    RETURNING reservation_id INTO v_res;

    INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count, nightly_price, checkin_date, checkout_date)
    VALUES (v_res, 2, 7,    2,  900000, v_day_in, v_day_out),
           (v_res, 2, NULL, 2,  900000, v_day_in, v_day_out),
           (v_res, 3, 12,   4, 1500000, v_day_in, v_day_out);

    RAISE NOTICE 'Seed 4: GROUP (res=%)', v_res;
END $$;

-- SEED 5: CANCELLED + refund (KH5, HN2, room 26 = Deluxe 106)
DO $$
DECLARE
    v_res BIGINT; v_rr BIGINT; v_pay BIGINT;
    v_day_in  DATE := CURRENT_DATE + 10;
    v_day_out DATE := CURRENT_DATE + 12;
BEGIN
    INSERT INTO reservations (hotel_id, customer_id, employee_id, booking_type,
                              expected_checkin, expected_checkout, reservation_status)
    VALUES (2, 5, 2, 'INDIVIDUAL', v_day_in, v_day_out, 'CONFIRMED')
    RETURNING reservation_id INTO v_res;

    INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count,
                                   nightly_price, checkin_date, checkout_date)
    VALUES (v_res, 6, 26, 2, 900000, v_day_in, v_day_out)
    RETURNING reservation_room_id INTO v_rr;

    INSERT INTO payments (reservation_id, employee_id, amount, payment_method, payment_type, payment_status)
    VALUES (v_res, 2, 500000, 'CARD', 'DEPOSIT', 'SUCCESS')
    RETURNING payment_id INTO v_pay;

    UPDATE reservations SET reservation_status='CANCELLED', note='Khách hủy trước 3 ngày'
     WHERE reservation_id = v_res;
    INSERT INTO refunds (payment_id, employee_id, refund_amount, refund_status, reason)
    VALUES (v_pay, 2, 500000, 'SUCCESS', 'Hoàn cọc do hủy trước hạn');

    RAISE NOTICE 'Seed 5: CANCELLED + refund (res=%, pay=%)', v_res, v_pay;
END $$;

-- SEED 6: PENDING (KH1, HN3, room 41 = Standard)
DO $$
DECLARE
    v_res BIGINT; v_rr BIGINT;
    v_day_in  DATE := CURRENT_DATE + 20;
    v_day_out DATE := CURRENT_DATE + 22;
BEGIN
    INSERT INTO reservations (hotel_id, customer_id, employee_id, booking_type,
                              expected_checkin, expected_checkout, reservation_status)
    VALUES (3, 1, NULL, 'INDIVIDUAL', v_day_in, v_day_out, 'PENDING')
    RETURNING reservation_id INTO v_res;

    INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count,
                                   nightly_price, checkin_date, checkout_date)
    VALUES (v_res, 9, NULL, 2, 500000, v_day_in, v_day_out)
    RETURNING reservation_room_id INTO v_rr;

    RAISE NOTICE 'Seed 6: PENDING (res=%)', v_res;
END $$;

-- SEED 7: NO_SHOW (KH2, HN4, room 61 = Standard)
DO $$
DECLARE
    v_res BIGINT; v_rr BIGINT;
    v_day_in  DATE := CURRENT_DATE - 3;
    v_day_out DATE := CURRENT_DATE - 1;
BEGIN
    INSERT INTO reservations (hotel_id, customer_id, employee_id, booking_type,
                              booking_date, expected_checkin, expected_checkout, reservation_status)
    VALUES (4, 2, 2, 'INDIVIDUAL', v_day_in - INTERVAL '5 days', v_day_in, v_day_out, 'CONFIRMED')
    RETURNING reservation_id INTO v_res;

    INSERT INTO reservation_rooms (reservation_id, room_type_id, room_id, guest_count,
                                   nightly_price, checkin_date, checkout_date)
    VALUES (v_res, 13, 61, 1, 500000, v_day_in, v_day_out)
    RETURNING reservation_room_id INTO v_rr;

    UPDATE reservations SET reservation_status='NO_SHOW' WHERE reservation_id = v_res;
    RAISE NOTICE 'Seed 7: NO_SHOW (res=%)', v_res;
END $$;

-- =====================================================================
-- 10. CHANGE REQUEST, HANDOVER, INCIDENT, CONTACT, BACKUP
-- =====================================================================
DO $$
DECLARE v_res BIGINT; v_rr BIGINT;
BEGIN
    SELECT rr.reservation_id, rr.reservation_room_id INTO v_res, v_rr
      FROM reservation_rooms rr JOIN reservations r USING (reservation_id)
     WHERE r.reservation_status='CHECKED_IN' LIMIT 1;

    IF v_res IS NOT NULL THEN
        INSERT INTO reservation_change_requests
            (reservation_room_id, request_type, old_checkout, requested_checkout, old_room_id, note)
        SELECT rr.reservation_room_id, 'EXTENSION', rr.checkout_date, rr.checkout_date + 1,
               rr.room_id, 'Khách muốn ở thêm 1 đêm'
          FROM reservation_rooms rr WHERE rr.reservation_room_id = v_rr;

        INSERT INTO incident_reports (reservation_id, reservation_room_id, reported_by,
                                      incident_type, severity, description, incident_status)
        VALUES (v_res, v_rr, 2, 'COMPLAINT', 'MEDIUM', 'Khách phản ánh điều hòa kêu to', 'OPEN'),
               (v_res, v_rr, 2, 'SPECIAL_REQUEST', 'LOW', 'Khách xin thêm 2 gối', 'RESOLVED');
    END IF;

    SELECT reservation_id INTO v_res FROM reservations
     WHERE reservation_status='CONFIRMED' AND customer_id=3 LIMIT 1;
    IF v_res IS NOT NULL THEN
        INSERT INTO handover_records (reservation_id, handed_by, received_by, handover_status, note)
        VALUES (v_res, 1, 2, 'PENDING', 'Khách VIP, cần chuẩn bị phòng view hồ');

        INSERT INTO reservation_contacts (reservation_id, employee_id, contact_method, contact_result, note)
        VALUES (v_res, 1, 'PHONE', 'CONFIRMED', 'Gọi xác nhận khách sẽ đến đúng giờ'),
               (v_res, 1, 'EMAIL', 'NO_ANSWER', 'Gửi email nhắc check-in, chưa phản hồi');
    END IF;
END $$;

INSERT INTO backup_records (backup_code, backup_type, file_path, file_size, checksum,
                            backup_status, created_by, started_at, finished_at)
VALUES
('BK20261201_030000', 'FULL', '/backup/hotel_full_20261201.dump', 104857600,
 'sha256:abcdef0123456789', 'SUCCESS', 8,
 now() - INTERVAL '19 days', now() - INTERVAL '19 days' + INTERVAL '5 minutes'),
('BK20261215_030000', 'FULL', '/backup/hotel_full_20261215.dump', 108000000,
 'sha256:fedcba9876543210', 'SUCCESS', 8,
 now() - INTERVAL '5 days', now() - INTERVAL '5 days' + INTERVAL '5 minutes');

-- =====================================================================
-- 11. RESET SEQUENCES sau khi INSERT explicit IDs (OVERRIDING SYSTEM VALUE)
-- =====================================================================
SELECT setval(pg_get_serial_sequence('hotels',     'hotel_id'),
              (SELECT COALESCE(MAX(hotel_id), 0) FROM hotels));
SELECT setval(pg_get_serial_sequence('room_types', 'room_type_id'),
              (SELECT COALESCE(MAX(room_type_id), 0) FROM room_types));
SELECT setval(pg_get_serial_sequence('rooms',      'room_id'),
              (SELECT COALESCE(MAX(room_id), 0) FROM rooms));
SELECT setval(pg_get_serial_sequence('customers',  'customer_id'),
              (SELECT COALESCE(MAX(customer_id), 0) FROM customers));

COMMIT;

-- =====================================================================
-- VERIFY SAU KHI CHẠY
-- =====================================================================
-- SELECT 'hotels' AS t, count(*) FROM hotels
-- UNION ALL SELECT 'room_types', count(*) FROM room_types
-- UNION ALL SELECT 'rooms', count(*) FROM rooms
-- UNION ALL SELECT 'customers', count(*) FROM customers
-- UNION ALL SELECT 'roles', count(*) FROM roles
-- UNION ALL SELECT 'employees', count(*) FROM employees
-- UNION ALL SELECT 'accounts', count(*) FROM accounts
-- UNION ALL SELECT 'services', count(*) FROM services
-- UNION ALL SELECT 'reservations', count(*) FROM reservations
-- UNION ALL SELECT 'reservation_rooms', count(*) FROM reservation_rooms
-- UNION ALL SELECT 'payments', count(*) FROM payments
-- UNION ALL SELECT 'refunds', count(*) FROM refunds
-- ORDER BY 1;