-- V4: danh mục dịch vụ mẫu cho từng khách sạn (Lễ tân ghi nhận dịch vụ phát sinh khi khách đang ở).
-- Chạy được cho cả hai bộ dữ liệu (demo và team); ON CONFLICT để chạy lại không sinh trùng.
INSERT INTO services (hotel_id, service_name, description, unit, current_price)
SELECT h.hotel_id, s.service_name, s.description, s.unit, s.price
  FROM hotels h
 CROSS JOIN (VALUES
        ('Ăn sáng buffet',     'Buffet sáng tại nhà hàng',          'suất',   150000),
        ('Giặt ủi',            'Giặt ủi quần áo, trả trong ngày',   'kg',      50000),
        ('Đưa đón sân bay',    'Xe riêng đưa hoặc đón sân bay',     'chuyến', 300000),
        ('Minibar',            'Đồ uống và đồ ăn nhẹ trong phòng',  'phần',    60000),
        ('Massage thư giãn',   'Massage 60 phút tại spa khách sạn', 'lượt',   450000)
      ) AS s(service_name, description, unit, price)
ON CONFLICT (hotel_id, service_name) DO NOTHING;
