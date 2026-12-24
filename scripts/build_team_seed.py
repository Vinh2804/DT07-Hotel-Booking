#!/usr/bin/env python3
"""Tạo database/seed/team/V2__team_data.sql từ các tệp CSV do nhóm sinh (database/seed/raw/).

Chạy:  python scripts/build_team_seed.py
Chỉ dùng thư viện chuẩn của Python. Kết quả có tính xác định (chạy lại ra cùng một tệp).

Các bước làm sạch (xem database/seed/QUALITY_REPORT.md) để dữ liệu nạp được vào lược đồ V1 mà vẫn giữ nguyên
mọi "sự kiện" nhóm đã sinh: khách hàng, nhân viên, khách sạn, loại phòng, phòng, phiếu đặt (ngày, trạng thái, giá),
lịch sử trạng thái.
"""
import csv, io, os, re, sys, json, datetime
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "database", "seed", "raw")
OUT = os.path.join(ROOT, "database", "seed", "team", "V2__team_data.sql")
REPORT = os.path.join(ROOT, "database", "seed", "QUALITY_REPORT.md")

def read(name):
    with open(os.path.join(RAW, name + ".csv"), encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))

H, E, C, RT, R = (read(n) for n in ["hotels", "employees", "customers", "room_types", "rooms"])
RS, RR, HS = (read(n) for n in ["reservations", "reservation_rooms", "reservation_status_history"])

stats = {}
def lit(v):  # hằng chuỗi SQL (PostgreSQL tự ép kiểu theo cột); None -> NULL
    if v is None: return "NULL"
    return "'" + str(v).replace("'", "''").replace("\n", " ").replace("\r", " ") + "'"
class Copy:
    """Gom dòng rồi xuất INSERT nhiều dòng (500 dòng một câu) để Flyway đọc được mà không cần COPY."""
    def __init__(self, table, cols): self.table, self.cols, self.rows = table, cols, []
    def add(self, *vals): self.rows.append("(" + ", ".join(lit(v) for v in vals) + ")")
    def sql(self):
        head = f"INSERT INTO {self.table} ({', '.join(self.cols)}) OVERRIDING SYSTEM VALUE VALUES\n"
        return "".join(head + ",\n".join(self.rows[i:i + 500]) + ";\n" for i in range(0, len(self.rows), 500))
def nz(v): return None if v is None or str(v).strip() == "" else v

out = []
out.append("""-- =====================================================================
-- HotelCore - Flyway V2 (bộ dữ liệu của NHÓM): sinh bởi scripts/build_team_seed.py từ database/seed/raw/*.csv
-- Đọc database/seed/QUALITY_REPORT.md để biết các bước làm sạch. KHÔNG sửa tay tệp này, hãy sửa script rồi chạy lại.
-- Mật khẩu tài khoản để placeholder; ứng dụng đặt lại bằng BCrypt (mật khẩu demo) khi khởi động.
-- =====================================================================
""")

# --- roles
roles = Copy("roles", ["role_id", "role_name", "description"])
for i, (n, d) in enumerate([("ADMIN", "Quản trị hệ thống"), ("MANAGER", "Quản lý khách sạn"), ("RECEPTIONIST", "Lễ tân"), ("CUSTOMER", "Khách hàng")], 1):
    roles.add(i, n, d)
ROLE_ID = {"ADMIN": 1, "MANAGER": 2, "RECEPTIONIST": 3, "CUSTOMER": 4}

# --- hotels (thêm hotel_code, city)
CITY_WORDS = ["Hà Nội", "Sài Gòn", "Đà Nẵng", "Nha Trang", "Phú Quốc", "Đà Lạt", "Huế", "Hội An", "Vũng Tàu"]
hot = Copy("hotels", ["hotel_id", "hotel_code", "hotel_name", "address", "city", "phone", "email", "hotel_status", "created_at"])
hotel_ids = set()
for h in H:
    city = next((w for w in CITY_WORDS if w in h["hotel_name"]), None)
    hot.add(h["hotel_id"], "KS%02d" % int(h["hotel_id"]), h["hotel_name"], h["address"], city, h["phone"], h["email"], h["hotel_status"], h["created_at"])
    hotel_ids.add(h["hotel_id"])

# --- customers
cus = Copy("customers", ["customer_id", "full_name", "phone", "email", "address", "identity_number", "created_at"])
for c in C: cus.add(c["customer_id"], c["full_name"], nz(c["phone"]), nz(c["email"]), nz(c["address"]), nz(c["identity_number"]), c["created_at"])

# --- employees
emp = Copy("employees", ["employee_id", "hotel_id", "full_name", "phone", "email", "position", "hire_date", "employee_status"])
for e in E: emp.add(e["employee_id"], nz(e["hotel_id"]), e["full_name"], nz(e["phone"]), nz(e["email"]), e["position"], nz(e["hire_date"]), e["employee_status"])

# --- room types, rooms (thêm hotel_id từ loại phòng)
rty = Copy("room_types", ["room_type_id", "hotel_id", "type_name", "description", "capacity", "base_price", "created_at"])
TYPE = {}
for t in RT:
    rty.add(t["room_type_id"], t["hotel_id"], t["type_name"], nz(t["description"]), t["capacity"], t["base_price"], t["created_at"])
    TYPE[t["room_type_id"]] = dict(hotel=t["hotel_id"], cap=int(t["capacity"]), price=int(t["base_price"]))
rom = Copy("rooms", ["room_id", "hotel_id", "room_type_id", "room_number", "floor", "room_status", "note"])
ROOM_TYPE, ROOMS_OF_TYPE = {}, defaultdict(list)
for r in R:
    rom.add(r["room_id"], TYPE[r["room_type_id"]]["hotel"], r["room_type_id"], r["room_number"], nz(r["floor"]), r["room_status"], nz(r["note"]))
    ROOM_TYPE[r["room_id"]] = r["room_type_id"]; ROOMS_OF_TYPE[r["room_type_id"]].append(r["room_id"])

# --- accounts: nhân viên trước (account_id = employee_id), rồi khách hàng
acc = Copy("accounts", ["account_id", "role_id", "customer_id", "employee_id", "username", "password_hash"])
aid = 0
for e in E:
    aid += 1; assert aid == int(e["employee_id"])
    acc.add(aid, ROLE_ID[e["position"]], None, e["employee_id"], e["email"].lower(), "DEMO_PASSWORD_PLACEHOLDER")
for c in C:
    aid += 1; acc.add(aid, ROLE_ID["CUSTOMER"], c["customer_id"], None, c["email"].lower(), "DEMO_PASSWORD_PLACEHOLDER")

# --- reservations + reservation_rooms
line_of = {l["reservation_id"]: l for l in RR}
LINE_STATUS = {"CANCELLED": "CANCELLED", "NO_SHOW": "CANCELLED", "COMPLETED": "COMPLETED"}  # còn lại ACTIVE
res_rows = []
for r in RS:
    l = line_of[r["reservation_id"]]
    res_rows.append(dict(r=r, l=l, status=r["reservation_status"], tid=l["room_type_id"], cin=l["checkin_date"], cout=l["checkout_date"]))
# Gán phòng cụ thể (tham lam theo ngày nhận) cho các dòng ACTIVE sao cho không chồng lịch; không đủ phòng thì để rỗng (đặt theo loại phòng)
busy = defaultdict(list)  # room_id -> [(cin, cout)]
def free(room, cin, cout): return all(cout <= a or cin >= b for a, b in busy[room])
assigned = {}
unassigned_active = 0
active_rows = sorted([x for x in res_rows if LINE_STATUS.get(x["status"], "ACTIVE") == "ACTIVE"], key=lambda x: (x["cin"], int(x["r"]["reservation_id"])))
for x in active_rows:
    pick = next((room for room in ROOMS_OF_TYPE[x["tid"]] if free(room, x["cin"], x["cout"])), None)
    if pick: busy[pick].append((x["cin"], x["cout"])); assigned[x["r"]["reservation_id"]] = pick
    else: unassigned_active += 1
for x in res_rows:  # dòng không chặn phòng (hủy, đã hoàn tất): ghi phòng đầu tiên của loại để giữ thông tin phòng
    if x["r"]["reservation_id"] not in assigned: assigned[x["r"]["reservation_id"]] = None if LINE_STATUS.get(x["status"], "ACTIVE") == "ACTIVE" else ROOMS_OF_TYPE[x["tid"]][0]

rsv = Copy("reservations", ["reservation_id", "hotel_id", "customer_id", "employee_id", "reservation_code", "booking_type", "booking_date",
                           "expected_checkin", "expected_checkout", "reservation_status", "special_request", "note", "actual_checkin", "actual_checkout"])
rrm = Copy("reservation_rooms", ["reservation_room_id", "reservation_id", "room_type_id", "room_id", "guest_count", "nightly_price", "checkin_date", "checkout_date", "room_booking_status"])
for x in res_rows:
    r, l = x["r"], x["l"]; st = x["status"]
    acin = (r["expected_checkin"] + " 14:00:00") if st in ("CHECKED_IN", "COMPLETED") else None
    acout = (r["expected_checkout"] + " 12:00:00") if st == "COMPLETED" else None
    rsv.add(r["reservation_id"], TYPE[x["tid"]]["hotel"], r["customer_id"], nz(r["employee_id"]), r["reservation_code"], r["booking_type"], r["booking_date"],
            r["expected_checkin"], r["expected_checkout"], st, nz(r["special_request"]), nz(r["note"]), acin, acout)
    rrm.add(l["reservation_room_id"], r["reservation_id"], x["tid"], assigned[r["reservation_id"]], l["guest_count"], l["nightly_price"], x["cin"], x["cout"], LINE_STATUS.get(st, "ACTIVE"))

# --- lịch sử trạng thái (giữ nguyên; changed_by là mã nhân viên = account_id của nhân viên đó)
his = Copy("reservation_status_history", ["history_id", "reservation_id", "old_status", "new_status", "changed_by", "changed_at", "reason"])
for h in HS: his.add(h["history_id"], h["reservation_id"], nz(h["old_status"]), h["new_status"], nz(h["changed_by"]), h["changed_at"], nz(h["reason"]))

for c in [roles, hot, cus, emp, rty, rom, acc, rsv, rrm, his]:
    out.append(c.sql() + "\n")
# đặt lại bộ đếm IDENTITY
seq = [("roles", "role_id"), ("hotels", "hotel_id"), ("customers", "customer_id"), ("employees", "employee_id"), ("room_types", "room_type_id"), ("rooms", "room_id"),
       ("accounts", "account_id"), ("reservations", "reservation_id"), ("reservation_rooms", "reservation_room_id"), ("reservation_status_history", "history_id")]
out.append("\n".join(f"SELECT setval(pg_get_serial_sequence('{t}', '{c}'), (SELECT COALESCE(MAX({c}), 1) FROM {t}));" for t, c in seq) + "\n")
open(OUT, "w", encoding="utf-8").write("".join(out))

# --- thống kê chất lượng dữ liệu gốc (để ghi báo cáo)
today = datetime.date(2026, 12, 23).isoformat()
raw_overlap = 0
A = defaultdict(list)
for l in RR: A[l["room_id"]].append((l["checkin_date"], l["checkout_date"]))
for room, ls in A.items():
    ls.sort(); end = None
    for a, b in ls:
        if end is not None and a < end: raw_overlap += 1
        end = b if end is None else max(end, b)
res_by_id = {r["reservation_id"]: r for r in RS}
q = dict(
    reservations=len(RS), customers=len(C), employees=len(E), hotels=len(H), rooms=len(R), room_types=len(RT), lines=len(RR), history=len(HS),
    raw_line_type_mismatch=sum(1 for l in RR if ROOM_TYPE[l["room_id"]] != l["room_type_id"]),
    raw_active_lines_of_cancelled_or_noshow=sum(1 for l in RR if l["room_booking_status"] == "ACTIVE" and res_by_id[l["reservation_id"]]["reservation_status"] in ("CANCELLED", "NO_SHOW")),
    raw_active_overlap_pairs=raw_overlap,
    history_last_matches=None,
    stale_pending_confirmed=sum(1 for r in RS if r["reservation_status"] in ("PENDING", "CONFIRMED") and r["expected_checkin"] < today),
    stale_checked_in=sum(1 for r in RS if r["reservation_status"] == "CHECKED_IN" and r["expected_checkout"] < today),
    completed_not_finished=sum(1 for r in RS if r["reservation_status"] == "COMPLETED" and r["expected_checkout"] >= today),
    booked_after_checkin=sum(1 for r in RS if r["booking_date"][:10] > r["expected_checkin"]),
    booking_before_hotel_created=sum(1 for r in RS if r["booking_date"][:10] < "2026-01-01"),
    unassigned_active_lines=unassigned_active,
)
last = {}
for h in sorted(HS, key=lambda h: (int(h["reservation_id"]), h["changed_at"], int(h["history_id"]))): last[h["reservation_id"]] = h["new_status"]
q["history_last_matches"] = round(sum(1 for rid, s in last.items() if s == res_by_id[rid]["reservation_status"]) / len(last), 3)
json.dump(q, open("/tmp/quality.json", "w"), ensure_ascii=False)
print(json.dumps(q, ensure_ascii=False, indent=1)); print("ghi", OUT, os.path.getsize(OUT) // 1024, "KB")
