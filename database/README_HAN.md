# Phần của Hân: Nhóm A (Tài khoản, Khách hàng, Tài xế, Phương tiện) và CRUD tài xế

## 1. Nội dung đã làm
- Bảng nhóm A: `USER`, `ADMIN`, `CUSTOMER`, `SHIPPER`, `SHIPPER_LICENSE`, `VEHICLE` (file `database/01_create_tables.sql`).
- Dữ liệu mẫu nhóm A (file `database/02_sample_data.sql`).
- Thủ tục thêm / sửa / xóa tài xế (file `database/04_procedures.sql`).
- Giao diện thêm / sửa / xóa tài xế (thư mục `app/`).

## 2. Các thay đổi theo góp ý của thầy
- `LoyaltyPoint` là thuộc tính dẫn xuất: không lưu trong `CUSTOMER`, tính bằng tổng `PointAmount` trong `POINT_TRANSACTION`.
- Bỏ quan hệ giữa `DELIVERY_ASSIGNMENT` và `VEHICLE`: xe của một lượt phân công là xe đã đăng ký của tài xế được phân công.
- Thêm quan hệ `BY_SHIPPER` giữa `SHIPPER` và `FEEDBACK` (tài xế vừa được đánh giá vừa là người viết đánh giá khách hàng).
- Bằng lái có thêm `IssueDate` và `ExpiryDate` để kiểm tra bằng còn hạn.

## 3. Cách chạy cơ sở dữ liệu
Cần MySQL 8.0.16 trở lên. Chạy theo đúng thứ tự (trên database mới):
1. `database/01_create_tables.sql`
2. `database/03_triggers.sql`
3. `database/02_sample_data.sql`
4. `database/04_procedures.sql`
5. `database/05_functions.sql`

Nếu đã có database cũ: `DROP DATABASE IF EXISTS parcel_delivery;` rồi chạy lại từ bước 1.

## 4. Cách chạy ứng dụng
1. Tạo file `.env`: `cp .env.example .env`, rồi điền `DB_PASSWORD` là mật khẩu MySQL.
2. Cài thư viện: `pip install -r requirements.txt`
3. Chạy: `python app/app.py`
4. Mở trình duyệt: http://127.0.0.1:5000/shippers

## 5. Quy tắc của các thủ tục tài xế
- `sp_InsertShipper`: tạo đồng thời `USER`, `SHIPPER`, `SHIPPER_LICENSE`, `VEHICLE` trong một transaction. Kiểm tra: tuổi từ 18, email và số điện thoại đúng định dạng và không trùng, CCCD 12 số, bằng lái còn hạn, biển số hợp lệ, loại bằng phù hợp loại xe. Mỗi lỗi có thông báo riêng.
- `sp_UpdateShipper`: sửa CCCD, trạng thái làm việc, ngày vào, admin quản lý; tài khoản bị khóa hoặc đã đóng phải ở trạng thái offline; tài xế đang có đơn nhận không được chuyển offline.
- `sp_DeleteShipper`: tài xế chưa có lịch sử thì xóa hẳn (dọn hồ sơ đăng ký nhầm); tài xế đã có lịch sử thì chuyển `AccountStatus = closed` và `offline` để giữ dữ liệu đơn hàng và thanh toán phục vụ đối soát; tài xế đang có đơn nhận thì báo lỗi, không xóa.

## 6. Dữ liệu mẫu
- Khách hàng: 91001 đến 91010; Admin: 91101 đến 91105; Tài xế: 91201 đến 91210; tài khoản chưa có vai trò: 91301 đến 91303.
- Mật khẩu mẫu: `Password@123` (lưu dạng SHA2-256).