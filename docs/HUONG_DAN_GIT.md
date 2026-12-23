# Đẩy HotelCore lên Git chung của nhóm

Quy ước của thầy: làm trên nhánh riêng, commit bằng tài khoản của mình, gộp qua pull request có người xem xét, không commit bí mật (mật khẩu, tệp `.env`), không sửa lịch sử sau khi gắn tag.

## A. Chuẩn bị một lần

```
git config --global user.name "Nguyen Van Vinh"
git config --global user.email "email-github-cua-ban@example.com"
git clone https://github.com/Shynnveo/DT07-Hotel-Booking.git
cd DT07-Hotel-Booking
git branch -a
```
Nếu repo nhóm dùng link khác thì thay bằng link đúng. Bạn phải là Collaborator của repo (nhờ chủ repo mời, rồi bấm Accept trong email). Lần push đầu, Git Credential Manager mở trình duyệt để đăng nhập GitHub.

## B. Đưa mã vào repo

1. Cập nhật và tạo nhánh riêng:
   ```
   git checkout main
   git pull
   git checkout -b feature/hotelcore-demo
   ```
   (nếu nhánh chính tên `master` thì thay `main` bằng `master`)

2. Chép **nội dung** của thư mục `hotelcore` (không chép bản thân thư mục) vào thư mục gốc của repo, để các thư mục `backend`, `frontend`, `database`, `docs`, `documents`, `scripts`, `test` và tệp `README.md`, `.gitignore`, `docker-compose.yml`, `.env.example` nằm ngay trong repo. Repo đã có thư mục trùng tên thì gộp vào, **không ghi đè tệp của bạn đồng đội**; nếu Windows hỏi ghi đè, chọn bỏ qua và báo nhóm.

3. Kiểm tra trước khi commit:
   ```
   git status
   ```
   **Không** được thấy `target/`, `.env` hay mật khẩu. Nếu thấy, dừng lại và kiểm tra `.gitignore`.

4. Commit theo từng phần (dễ xem xét, và lịch sử đóng góp rõ ràng):
   ```
   git add database/
   git commit -m "Them migration V1 (luoc do 23 bang) va V2 (du lieu mau)"

   git add backend/
   git commit -m "Them backend Spring Boot: 23 entity, API dat phong, dang nhap"

   git add frontend/
   git commit -m "Them giao dien web khach hang va quan tri noi voi API"

   git add README.md .gitignore docker-compose.yml .env.example docs/ documents/ scripts/ test/
   git commit -m "Them tai lieu huong dan, docker compose, script ho tro"
   ```

5. Đẩy lên:
   ```
   git push -u origin feature/hotelcore-demo
   ```

6. Trên GitHub: bấm **Compare & pull request**, điền mô tả (mẫu bên dưới), chọn Reviewers (Quang Vinh hoặc Vương), bấm **Create pull request**.

Mẫu mô tả: "Thêm bản demo HotelCore: lược đồ 23 bảng (Flyway V1) và dữ liệu mẫu (V2); backend Spring Boot (Entity JPA, API tìm phòng, đặt phòng, huỷ, xác nhận, thu tiền, nhận và trả phòng, đăng nhập hai vai trò); giao diện web nối API. Cách chạy: xem README (docker compose up --build). Đã thử trên PostgreSQL 16."

## C. Sau khi pull request được gộp

```
git checkout main
git pull
git branch -d feature/hotelcore-demo
```

## D. Sự cố thường gặp

| Sự cố | Cách xử lý |
|---|---|
| `Permission denied` / 403 khi push | Chưa là Collaborator hoặc chưa Accept lời mời |
| `rejected` / `non-fast-forward` | Chạy `git pull` rồi push lại; không dùng `push --force` |
| `CONFLICT` khi pull | Mở tệp, tìm `<<<<<<<` và `>>>>>>>`, giữ phần đúng, xoá các dấu, `git add` tệp, `git commit`; không chắc thì nhờ nhóm |
| Lỡ add nhầm `target/` hoặc tệp mật khẩu (chưa commit) | `git restore --staged tên-tệp` rồi thêm vào `.gitignore` |
| Lỡ commit mật khẩu hoặc đã push | Báo nhóm ngay và đổi mật khẩu PostgreSQL |
| Không quen dòng lệnh | Dùng GitHub Desktop: Clone, tạo Branch, tích chọn tệp, Commit, Push, Create Pull Request |

## E. Lưu ý riêng của repo này

- Thư mục `database/migrations/` là nguồn duy nhất của lược đồ; Maven tự đưa vào ứng dụng khi build. **Không sửa V1 và V2 sau khi đã chạy**, thêm V3, V4 cho thay đổi mới.
- Thư mục `frontend/` là nguồn duy nhất của giao diện; Maven tự đưa vào `static`.
- Nếu nhóm muốn tách `frontend/` chạy riêng (ví dụ cổng khác), mở `http://.../index.html?api=http://localhost:8080` (đã bật CORS cho `/api/**`).
