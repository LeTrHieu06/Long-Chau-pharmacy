# TheoDoiKhoa.sql

## 前提（憶測）

NV1 và NV2 chạy giao tác ở hai cửa sổ riêng. Người quan sát mở cửa sổ thứ ba trên cùng CSDL và tự chạy script ngay khi một phiên đang chờ phiên kia.

## 条件

Để quan sát một lần chờ khóa, cửa sổ theo dõi phải kết nối đúng CSDL thí nghiệm và chạy truy vấn khi phiên bị chặn vẫn đang chờ.

## 結果の見方

1. Xem kết quả đầu tiên để biết phiên nào đang chờ, phiên nào đang chặn, loại chờ, thời gian chờ và mức cô lập của phiên đang chờ. Nếu thời điểm đó không có phiên chờ khóa của phiên khác, kết quả này trống.
2. Đối chiếu mã phiên với kết quả thứ hai để xem bảng, chỉ mục, chế độ khóa và trạng thái khóa của từng phiên.

## 例えば

TH4: khi NV2 chèn hóa đơn trong lúc NV1 tổng hợp theo ngày ở mức `SERIALIZABLE`, kiểm tra xem NV2 có chờ NV1 và NV1 có giữ khóa `RangeS-S` trên `IX_HoaDon_NgayLap` hay không.
