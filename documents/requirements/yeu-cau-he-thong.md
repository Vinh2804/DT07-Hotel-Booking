# **YÊU CẦU HỆ THỐNG**

**Đề tài: Xây dựng hệ thống quản lý khách sạn và đặt phòng**

Dưới đây là phần yêu cầu hệ thống được xây dựng dựa trên nghiệp vụ khách sạn và 23 bảng trong cơ sở dữ liệu của đồ án. Nội dung sử dụng cách diễn đạt đơn giản, dễ hiểu, có thể đưa trực tiếp vào báo cáo.

## **1. Mục tiêu của hệ thống**

Hệ thống được xây dựng nhằm hỗ trợ khách sạn quản lý các hoạt động kinh doanh và phục vụ khách hàng trên một nền tảng thống nhất.

Cụ thể, hệ thống cần đáp ứng các mục tiêu sau:

- Quản lý thông tin khách sạn, phòng, loại phòng và giá phòng.
- Hỗ trợ khách hàng tìm kiếm phòng còn trống và thực hiện đặt phòng.
- Hỗ trợ nhân viên tiếp nhận, xác nhận và xử lý các yêu cầu đặt phòng.
- Quản lý thông tin khách hàng, nhân viên và tài khoản đăng nhập.
- Theo dõi quá trình nhận phòng, trả phòng và sử dụng dịch vụ.
- Quản lý thanh toán, hoàn tiền và các khoản phát sinh.
- Theo dõi lịch sử hoạt động, sự cố và quá trình bàn giao công việc.
- Đảm bảo dữ liệu được lưu trữ an toàn, chính xác và hạn chế trùng lặp.

## **2. Các đối tượng sử dụng hệ thống**

Hệ thống có 3 nhóm người dùng chính:

| Đối tượng     | Vai trò                            | Chức năng chính                                                                             |
| ------------- | ---------------------------------- | ------------------------------------------------------------------------------------------- |
| Khách hàng    | Người sử dụng dịch vụ khách sạn    | Tìm kiếm phòng, đặt phòng, xem thông tin đặt phòng, yêu cầu thay đổi hoặc hủy đặt phòng.    |
| Nhân viên     | Người trực tiếp vận hành khách sạn | Quản lý đặt phòng, phân phòng, tiếp nhận khách, thanh toán, quản lý dịch vụ và xử lý sự cố. |
| Quản trị viên | Người quản lý hệ thống             | Quản lý tài khoản, phân quyền, theo dõi hoạt động và quản lý sao lưu dữ liệu.               |

## **3. Yêu cầu chức năng của hệ thống**

Yêu cầu chức năng là những công việc mà hệ thống phải thực hiện để phục vụ người dùng.

### **3.1. Chức năng quản lý thông tin khách sạn**

Hệ thống cần cho phép quản lý thông tin cơ bản của khách sạn, bao gồm:

- Thêm, sửa và cập nhật thông tin khách sạn.
- Quản lý tên, địa chỉ, thành phố, số điện thoại và email.
- Quản lý trạng thái hoạt động của khách sạn.
- Quản lý danh sách loại phòng thuộc từng khách sạn.
- Quản lý thông tin phòng như số phòng, tầng, loại phòng và trạng thái.
- Quản lý giá phòng theo từng loại phòng và thời gian áp dụng.

### **3.2. Chức năng tìm kiếm và đặt phòng**

Đây là chức năng quan trọng nhất của hệ thống.

Hệ thống cần cho phép khách hàng:

- Tìm kiếm phòng theo khách sạn.
- Chọn ngày nhận phòng và ngày trả phòng.
- Nhập số lượng khách lưu trú.
- Lựa chọn loại phòng phù hợp.
- Xem giá phòng và tình trạng phòng còn trống.
- Tạo yêu cầu đặt phòng.
- Nhận thông tin xác nhận đặt phòng.
- Theo dõi trạng thái đặt phòng.

Hệ thống cần kiểm tra tình trạng phòng trước khi xác nhận đặt phòng, tránh trường hợp một phòng bị đặt trùng trong cùng khoảng thời gian.

### **3.3. Chức năng quản lý khách hàng**

Hệ thống cần hỗ trợ:

- Thêm thông tin khách hàng mới.
- Cập nhật họ tên, số điện thoại, email và địa chỉ.
- Lưu trữ thông tin giấy tờ tùy thân.
- Tra cứu thông tin khách hàng.
- Xem lịch sử đặt phòng của khách hàng.
- Quản lý thông tin khách lưu trú trong từng phòng đặt.

### **3.4. Chức năng quản lý nhân viên và tài khoản**

Hệ thống cần cho phép:

- Thêm, sửa và cập nhật thông tin nhân viên.
- Quản lý vị trí công việc và trạng thái làm việc.
- Tạo tài khoản đăng nhập cho khách hàng và nhân viên.
- Quản lý tên đăng nhập và mật khẩu đã mã hóa.
- Phân quyền tài khoản theo vai trò.
- Cho phép người dùng đăng nhập và sử dụng chức năng phù hợp với quyền được cấp.

### **3.5. Chức năng quản lý đặt phòng và phân phòng**

Nhân viên có thể thực hiện các công việc sau:

- Xem danh sách các lượt đặt phòng.
- Xác nhận hoặc cập nhật trạng thái đặt phòng.
- Gán phòng thực tế cho khách hàng.
- Theo dõi thời gian phân phòng.
- Thực hiện đổi phòng khi khách có yêu cầu.
- Tiếp nhận yêu cầu gia hạn thời gian lưu trú.
- Ghi nhận thông tin khách lưu trú trong từng phòng.
- Theo dõi lịch sử thay đổi trạng thái đặt phòng.

### **3.6. Chức năng quản lý nhận phòng và trả phòng**

Hệ thống cần hỗ trợ quy trình nhận phòng và trả phòng:

**Khi khách nhận phòng:**

- Kiểm tra thông tin đặt phòng.
- Xác nhận thông tin khách lưu trú.
- Kiểm tra phòng đã được phân.
- Ghi nhận thời gian nhận phòng thực tế.

**Khi khách trả phòng:**

- Kiểm tra thông tin lưu trú.
- Tổng hợp chi phí phòng và dịch vụ đã sử dụng.
- Ghi nhận thời gian trả phòng thực tế.
- Cập nhật trạng thái đặt phòng và tình trạng phòng.

### **3.7. Chức năng quản lý thanh toán và hoàn tiền**

Hệ thống cần cho phép:

- Ghi nhận các giao dịch thanh toán.
- Quản lý mã giao dịch, số tiền và phương thức thanh toán.
- Theo dõi trạng thái thanh toán.
- Quản lý các khoản hoàn tiền cho khách hàng.
- Lưu lại thời gian và lý do hoàn tiền.
- Theo dõi nhân viên thực hiện giao dịch.

### **3.8. Chức năng quản lý dịch vụ khách sạn**

Hệ thống cần hỗ trợ:

- Thêm, sửa và xóa thông tin dịch vụ.
- Quản lý tên dịch vụ, mô tả và đơn giá.
- Cập nhật trạng thái hoạt động của dịch vụ.
- Ghi nhận dịch vụ khách hàng đã sử dụng.
- Quản lý số lượng và đơn giá tại thời điểm sử dụng.
- Tính chi phí dịch vụ vào tổng chi phí lưu trú.

Ví dụ: Giặt là, ăn uống, đưa đón hoặc các dịch vụ khác do khách sạn cung cấp.

### **3.9. Chức năng quản lý yêu cầu và chăm sóc khách hàng**

Hệ thống cần cho phép:

- Ghi nhận các lần nhân viên liên hệ với khách hàng.
- Lưu lại phương thức và kết quả liên hệ.
- Tiếp nhận yêu cầu đổi phòng hoặc gia hạn phòng.
- Theo dõi trạng thái xử lý yêu cầu.
- Ghi nhận nhân viên phụ trách.
- Lưu lại thông tin khách hàng đã được thông báo về kết quả xử lý.

### **3.10. Chức năng quản lý sự cố và bàn giao**

Hệ thống cần hỗ trợ:

- Ghi nhận các sự cố phát sinh trong quá trình khách lưu trú.
- Phân loại sự cố và mức độ nghiêm trọng.
- Ghi nhận nhân viên báo cáo và nhân viên xử lý.
- Theo dõi trạng thái xử lý sự cố.
- Lưu thông tin bàn giao công việc giữa các nhân viên.
- Ghi nhận người bàn giao, người tiếp nhận và thời gian bàn giao.

### **3.11. Chức năng quản lý nhật ký và sao lưu dữ liệu**

Hệ thống cần cho phép:

- Ghi nhận hoạt động của người dùng.
- Lưu thông tin thao tác, đối tượng được thao tác và thời gian thực hiện.
- Theo dõi lịch sử hoạt động để phục vụ kiểm tra khi cần thiết.
- Ghi nhận thông tin các lần sao lưu dữ liệu.
- Theo dõi trạng thái sao lưu và khôi phục dữ liệu.
- Lưu thông tin tài khoản thực hiện sao lưu hoặc khôi phục.

## **4. Yêu cầu phi chức năng của hệ thống**

Yêu cầu phi chức năng là những tiêu chí về chất lượng, hiệu suất và mức độ an toàn mà hệ thống cần đáp ứng.

| STT | Yêu cầu               | Mô tả                                                                                                          |
| --- | --------------------- | -------------------------------------------------------------------------------------------------------------- |
| 1   | Hiệu năng             | Hệ thống cần phản hồi nhanh khi tìm kiếm phòng, tra cứu thông tin và thực hiện đặt phòng.                      |
| 2   | Tính chính xác        | Dữ liệu đặt phòng, thanh toán và thông tin khách hàng phải được lưu trữ chính xác.                             |
| 3   | Tính toàn vẹn         | Sử dụng khóa chính, khóa ngoại và các ràng buộc để tránh dữ liệu sai lệch.                                     |
| 4   | Chống đặt phòng trùng | Không cho phép hai lượt đặt phòng sử dụng cùng một phòng vật lý trong các khoảng thời gian bị trùng nhau.      |
| 5   | Bảo mật               | Mật khẩu phải được mã hóa; người dùng chỉ được truy cập các chức năng theo quyền được cấp.                     |
| 6   | Tính ổn định          | Hệ thống cần hoạt động ổn định khi có nhiều người dùng truy cập cùng lúc.                                      |
| 7   | Khả năng mở rộng      | Có thể bổ sung khách sạn, phòng, dịch vụ và chức năng mới khi cần thiết.                                       |
| 8   | Khả năng bảo trì      | Cấu trúc chương trình và cơ sở dữ liệu cần được tổ chức rõ ràng, dễ sửa đổi.                                   |
| 9   | Sao lưu và khôi phục  | Dữ liệu cần được sao lưu định kỳ và có khả năng khôi phục khi xảy ra sự cố.                                    |
| 10  | Khả năng tương thích  | Hệ thống được xây dựng bằng Java Spring Boot, PostgreSQL và Redis, có thể triển khai trong môi trường phù hợp. |

## **5. Yêu cầu về công nghệ**

Đồ án sử dụng các công nghệ sau:

| Công nghệ                   | Vai trò                                                             |
| --------------------------- | ------------------------------------------------------------------- |
| Java                        | Ngôn ngữ lập trình chính của hệ thống.                              |
| Spring Boot                 | Xây dựng ứng dụng Backend và xử lý nghiệp vụ.                       |
| Spring Data JPA / Hibernate | Kết nối và thao tác với cơ sở dữ liệu thông qua các đối tượng Java. |
| PostgreSQL                  | Lưu trữ và quản lý dữ liệu chính của hệ thống.                      |
| Redis                       | Lưu bộ nhớ đệm để tăng tốc độ tìm kiếm phòng còn trống.             |
| Flyway                      | Quản lý các phiên bản và thay đổi cấu trúc cơ sở dữ liệu.           |
| Docker                      | Hỗ trợ đóng gói và triển khai các thành phần của hệ thống.          |
| GitHub                      | Quản lý mã nguồn và phối hợp làm việc nhóm.                         |

## **6. Yêu cầu về dữ liệu và cơ sở dữ liệu**

Cơ sở dữ liệu cần đáp ứng các yêu cầu:

- Có tối thiểu 12 bảng dữ liệu; mô hình hiện tại của đồ án có 23 bảng.
- Các bảng được thiết kế theo chuẩn hóa 3NF.
- Mỗi bảng có khóa chính và các khóa ngoại phù hợp.
- Có các ràng buộc `NOT NULL`, `UNIQUE`, `CHECK`, `DEFAULT`.
- Đảm bảo mối quan hệ giữa các bảng được thiết lập chính xác.
- Có dữ liệu mẫu để kiểm tra các chức năng.
- Có ít nhất 10.000 bản ghi trong bảng giao dịch chính và ít nhất 100.000 bản ghi trong một bảng theo yêu cầu đồ án.
- Xây dựng truy vấn SQL, View, Function, Stored Procedure, Trigger và Index.
- Có cơ chế kiểm soát truy cập và sao lưu, khôi phục dữ liệu.

## **7. Yêu cầu về hiệu năng và xử lý đồng thời**

Đây là phần quan trọng để chứng minh hệ thống không chỉ quản lý dữ liệu mà còn xử lý được các tình huống thực tế.

- Sử dụng Redis để lưu tạm kết quả tìm kiếm phòng còn trống.
- Khi khách hàng đặt phòng thành công, hệ thống phải cập nhật hoặc xóa dữ liệu cache liên quan để tránh hiển thị thông tin phòng không chính xác.
- Sử dụng Exclusion Constraint trong PostgreSQL để ngăn chặn việc phân cùng một phòng cho hai lượt lưu trú có thời gian bị trùng nhau.
- Sử dụng Transaction để đảm bảo các thao tác quan trọng được thực hiện đầy đủ hoặc được hoàn tác khi xảy ra lỗi.
- Kiểm tra tình huống nhiều khách hàng cùng đặt một phòng tại một thời điểm.

## **8. Quy trình hoạt động tổng quát của hệ thống**

Quy trình cơ bản từ khi khách hàng tìm phòng đến khi trả phòng được mô tả như sau:

**Bước 1. Tìm kiếm phòng**

Khách hàng nhập ngày nhận phòng, ngày trả phòng và số lượng khách.

**Bước 2. Kiểm tra phòng trống**

Hệ thống kiểm tra dữ liệu phòng và lịch đặt phòng.

**Bước 3. Tạo yêu cầu đặt phòng**

Khách hàng chọn phòng và gửi yêu cầu đặt phòng.

**Bước 4. Xác nhận đặt phòng**

Hệ thống kiểm tra lại tình trạng phòng và ghi nhận đặt phòng.

**Bước 5. Nhận phòng và lưu trú**

Nhân viên phân phòng, xác nhận khách và ghi nhận dịch vụ sử dụng.

**Bước 6. Thanh toán và trả phòng**

Hệ thống tổng hợp chi phí, ghi nhận thanh toán và hoàn tất lưu trú.

## **9. Kết luận**

Hệ thống quản lý khách sạn và đặt phòng được xây dựng nhằm tự động hóa các hoạt động quản lý phòng, khách hàng, đặt phòng, thanh toán và dịch vụ. Hệ thống sử dụng PostgreSQL để quản lý dữ liệu chính, Redis để tăng tốc độ tìm kiếm phòng và Java Spring Boot để xử lý nghiệp vụ.

Thông qua việc kết hợp các chức năng quản lý, các ràng buộc toàn vẹn dữ liệu và cơ chế xử lý đồng thời, hệ thống hướng đến mục tiêu hoạt động chính xác, an toàn, ổn định và phù hợp với nghiệp vụ quản lý khách sạn.

