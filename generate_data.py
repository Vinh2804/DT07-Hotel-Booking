import random
import os
import csv
from datetime import datetime, timedelta
from faker import Faker

# Khởi tạo Faker tiếng Việt
fake = Faker('vi_VN')
random.seed(42)

# Thư mục lưu các file CSV xuất ra
OUTPUT_DIR = "data_csv"
os.makedirs(OUTPUT_DIR, exist_ok=True)

def write_csv(filename, headers, rows):
    path = os.path.join(OUTPUT_DIR, filename)
    with open(path, 'w', encoding='utf-8', newline='') as f:
        writer = csv.writer(f)
        writer.writerow(headers)
        writer.writerows(rows)
    print(f"-> Đã tạo xong {filename}: {len(rows)} dòng")

# ---------------------------------------------------------------------
# 1. hotels (5 khách sạn) - Khớp schema mới: thêm hotel_code, city; bỏ description
# ---------------------------------------------------------------------
hotels = []
hotel_templates = [
    ("HN01", "Khách sạn Grand Hà Nội", "12 Lý Thường Kiệt, Hoàn Kiếm", "Hà Nội"),
    ("SG01", "Khách sạn Sài Gòn Pearl", "100 Lê Lợi, Quận 1", "Hồ Chí Minh"),
    ("DN01", "Khách sạn Đà Nẵng Ocean", "78 Bạch Đằng, Hải Châu", "Đà Nẵng"),
    ("NT01", "Khách sạn Nha Trang Bay", "45 Trần Phú, Lộc Thọ", "Khánh Hòa"),
    ("PQ01", "Khách sạn Phú Quốc Resort", "250 Trần Hưng Đạo, Dương Đông", "Kiên Giang"),
]
for i, (code, name, addr, city) in enumerate(hotel_templates, 1):
    hotels.append([
        i, code, name, addr, city,
        f"0243{random.randint(100000,999999)}", f"contact{i}@hoteldt07.vn",
        "ACTIVE", "2026-01-01 08:00:00"
    ])
write_csv(
    "hotels.csv",
    ["hotel_id", "hotel_code", "hotel_name", "address", "city", "phone", "email", "hotel_status", "created_at"],
    hotels
)

# ---------------------------------------------------------------------
# 2. room_types (20 loại phòng)
# ---------------------------------------------------------------------
room_types = []
hotel_room_types = {h_id: [] for h_id in range(1, 6)}
rt_templates = [
    ("Standard", 2, 500000),
    ("Deluxe", 2, 900000),
    ("Family", 4, 1500000),
    ("Suite", 2, 2500000)
]
rt_id = 1
for h_id in range(1, 6):
    for t_name, cap, price in rt_templates:
        rt_row = [rt_id, h_id, t_name, f"Phòng {t_name} tiện nghi", cap, price, "2026-01-01 08:00:00"]
        room_types.append(rt_row)
        hotel_room_types[h_id].append(rt_row)
        rt_id += 1
write_csv(
    "room_types.csv",
    ["room_type_id", "hotel_id", "type_name", "description", "capacity", "base_price", "created_at"],
    room_types
)

# ---------------------------------------------------------------------
# 3. rooms (100 phòng) - Khớp schema mới: thêm hotel_id khớp với room_types
# ---------------------------------------------------------------------
rooms = []
rooms_by_type = {rt[0]: [] for rt in room_types}
r_id = 1
for rt in room_types:
    rt_id_val, h_id_val = rt[0], rt[1]
    for floor in range(1, 6):
        room_number = f"{floor}{rt_id_val:02d}"
        room_row = [r_id, h_id_val, rt_id_val, room_number, floor, "ACTIVE", "Phòng sạch đẹp"]
        rooms.append(room_row)
        rooms_by_type[rt_id_val].append(r_id)
        r_id += 1
write_csv(
    "rooms.csv",
    ["room_id", "hotel_id", "room_type_id", "room_number", "floor", "room_status", "note"],
    rooms
)

# ---------------------------------------------------------------------
# 4. customers (2.000 khách hàng) - Đảm bảo UNIQUE phone, email, identity_number
# ---------------------------------------------------------------------
customers = []
used_cccd = set()
used_phones = set()
for c_id in range(1, 2001):
    while True:
        cccd = f"0{random.randint(10,99)}{random.randint(100000000,999999999)}"
        if cccd not in used_cccd:
            used_cccd.add(cccd)
            break
    while True:
        phone = f"09{random.randint(10000000,99999999)}"
        if phone not in used_phones:
            used_phones.add(phone)
            break
    full_name = fake.name().strip()
    if not full_name:
        full_name = f"Khách Hàng {c_id}"
    customers.append([
        c_id, full_name, phone, f"khach{c_id}@gmail.com",
        fake.address().replace("\n", ", "), cccd, "2026-01-01 09:00:00"
    ])
write_csv(
    "customers.csv",
    ["customer_id", "full_name", "phone", "email", "address", "identity_number", "created_at"],
    customers
)

# ---------------------------------------------------------------------
# 5. employees (30 nhân viên) - Đảm bảo UNIQUE email
# ---------------------------------------------------------------------
employees = []
positions = ["ADMIN", "MANAGER", "RECEPTIONIST"]
for e_id in range(1, 31):
    employees.append([
        e_id, random.randint(1, 5), fake.name().strip(),
        f"09{random.randint(10000000,99999999)}",
        f"nv{e_id}@hoteldt07.vn", random.choice(positions), "2025-06-01", "ACTIVE"
    ])
write_csv(
    "employees.csv",
    ["employee_id", "hotel_id", "full_name", "phone", "email", "position", "hire_date", "employee_status"],
    employees
)

# ---------------------------------------------------------------------
# 6 & 7. reservations (10.000 đơn) & reservation_rooms
# - Fix lỗi GROUP: đặt 2-3 phòng cùng khách sạn
# - Fix lỗi trùng ngày: kiểm tra khoảng [checkin, checkout) theo từng room_id
# - Khớp schema mới: thêm hotel_id, actual_checkin, actual_checkout
# ---------------------------------------------------------------------
reservations = []
res_rooms = []
statuses = ["PENDING", "CONFIRMED", "CHECKED_IN", "COMPLETED", "CANCELLED", "NO_SHOW"]
b_types = ["INDIVIDUAL", "GROUP"]
start_base = datetime(2025, 1, 1)

# Lưu lịch đã đặt của từng phòng (chỉ tính các dòng ACTIVE): room_id -> list of (checkin_date, checkout_date)
room_booked_ranges = {r[0]: [] for r in rooms}

def is_room_available(room_id, cin, cout):
    for existing_in, existing_out in room_booked_ranges[room_id]:
        # Giao nhau của [cin, cout) và [existing_in, existing_out)
        if cin < existing_out and existing_in < cout:
            return False
    return True

def find_available_rooms(hotel_id, needed_count, cin, cout, used_in_this_res):
    """Tìm các phòng còn trống trong khoảng [cin, cout) thuộc đúng hotel_id."""
    chosen = []
    # Trộn ngẫu nhiên các loại phòng của khách sạn đó
    rt_list = hotel_room_types[hotel_id][:]
    random.shuffle(rt_list)
    for rt in rt_list:
        rt_id_val = rt[0]
        candidate_rooms = rooms_by_type[rt_id_val][:]
        random.shuffle(candidate_rooms)
        for r_id_val in candidate_rooms:
            if r_id_val in used_in_this_res:
                continue
            if is_room_available(r_id_val, cin, cout):
                chosen.append((rt, r_id_val))
                used_in_this_res.add(r_id_val)
                if len(chosen) == needed_count:
                    return chosen
    return chosen

rr_id = 1
for res_id in range(1, 10001):
    h_id = random.randint(1, 5)
    c_id = random.randint(1, 2000)
    e_id = random.randint(1, 30)
    res_code = f"RES{res_id:06d}"
    b_type = random.choice(b_types)
    needed_rooms = random.randint(2, 3) if b_type == "GROUP" else 1

    # Cố gắng chọn khoảng ngày còn đủ phòng trống (tối đa thử 30 lần)
    selected_rooms = []
    checkin = None
    checkout = None
    for _ in range(30):
        # Mở rộng dải ngày lên ~1.800 ngày (~5 năm) để 10.000 đơn không bao giờ bị nghẹt phòng
        cin_dt = start_base + timedelta(days=random.randint(0, 1800))
        cout_dt = cin_dt + timedelta(days=random.randint(1, 5))
        cin_d, cout_d = cin_dt.date(), cout_dt.date()
        found = find_available_rooms(h_id, needed_rooms, cin_d, cout_d, set())
        if len(found) == needed_rooms:
            selected_rooms = found
            checkin, checkout = cin_dt, cout_dt
            break

    # Trường hợp hiếm không đủ phòng trống sau 30 lần thử -> cho room_id = None (chưa phân phòng)
    if not selected_rooms:
        cin_dt = start_base + timedelta(days=random.randint(0, 1800))
        cout_dt = cin_dt + timedelta(days=random.randint(1, 5))
        checkin, checkout = cin_dt, cout_dt
        rt_pool = hotel_room_types[h_id]
        selected_rooms = [(random.choice(rt_pool), None) for _ in range(needed_rooms)]

    b_date = checkin - timedelta(days=random.randint(1, 30))
    status = random.choice(statuses)

    # Xử lý actual_checkin / actual_checkout khớp ràng buộc ck_res_actual
    actual_checkin = ""
    actual_checkout = ""
    if status == "CHECKED_IN":
        actual_checkin = (checkin + timedelta(hours=14)).strftime("%Y-%m-%d %H:%M:%S")
    elif status == "COMPLETED":
        actual_checkin = (checkin + timedelta(hours=14)).strftime("%Y-%m-%d %H:%M:%S")
        actual_checkout = (checkout + timedelta(hours=11)).strftime("%Y-%m-%d %H:%M:%S")

    reservations.append([
        res_id, h_id, c_id, e_id, res_code, b_type,
        b_date.strftime("%Y-%m-%d %H:%M:%S"),
        checkin.strftime("%Y-%m-%d"), checkout.strftime("%Y-%m-%d"),
        status, "", "", actual_checkin, actual_checkout
    ])

    # Xác định trạng thái từng phòng đặt
    if status == "CANCELLED":
        rr_status = "CANCELLED"
    elif status == "COMPLETED":
        rr_status = "COMPLETED"
    else:
        rr_status = "ACTIVE"

    for rt, r_id_val in selected_rooms:
        if r_id_val is not None and rr_status == "ACTIVE":
            room_booked_ranges[r_id_val].append((checkin.date(), checkout.date()))
        res_rooms.append([
            rr_id, res_id, rt[0], "" if r_id_val is None else r_id_val,
            random.randint(1, rt[4]), rt[5],
            checkin.strftime("%Y-%m-%d"), checkout.strftime("%Y-%m-%d"),
            rr_status
        ])
        rr_id += 1

write_csv(
    "reservations.csv",
    [
        "reservation_id", "hotel_id", "customer_id", "employee_id", "reservation_code",
        "booking_type", "booking_date", "expected_checkin", "expected_checkout",
        "reservation_status", "special_request", "note", "actual_checkin", "actual_checkout"
    ],
    reservations
)
write_csv(
    "reservation_rooms.csv",
    [
        "reservation_room_id", "reservation_id", "room_type_id", "room_id",
        "guest_count", "nightly_price", "checkin_date", "checkout_date", "room_booking_status"
    ],
    res_rooms
)

# ---------------------------------------------------------------------
# 8. reservation_status_history (100.000 bản ghi)
# - changed_by tham chiếu accounts(account_id): dùng 1..8 khớp 12_insert_seed_data.sql
# ---------------------------------------------------------------------
history = []
h_id = 1
for res in reservations:
    res_id = res[0]
    b_time = datetime.strptime(res[6], "%Y-%m-%d %H:%M:%S")
    prev_st = "PENDING"
    for step in range(10):
        new_st = random.choice(statuses)
        t = b_time + timedelta(hours=step * 2)
        history.append([
            h_id, res_id, prev_st, new_st,
           random.randint (1, 8), t.strftime("%Y-%m-%d %H:%M:%S"), "Cap nhat tu dong"
        ])
        prev_st = new_st
        h_id += 1

write_csv(
    "reservation_status_history.csv",
    ["history_id", "reservation_id", "old_status", "new_status", "changed_by", "changed_at", "reason"],
    history
)
print("\n=== HOÀN TẤT SINH DỮ LIỆU! Mở thư mục 'data_csv' để xem 8 file mới ===")