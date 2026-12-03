# TinhDoanhThuTrongNgay.sql

## 前提（憶測）

NV1 mở báo cáo cuối ca để đối chiếu số hóa đơn và doanh thu với danh sách hóa đơn trong ngày. Mục 8.2 của bản phân công yêu cầu lặp lại truy vấn tổng hợp. Trong [TinhDoanhThuTrongNgay.sql](../PhantomRead/TinhDoanhThuTrongNgay.sql), NV1 đọc danh sách hóa đơn ở lần thứ hai.

## 条件

NV1 đọc hai phần báo cáo trong cùng một giao tác `REPEATABLE READ`, với cùng điều kiện ngày. Trong khoảng chờ 15 giây giữa hai lần đọc, NV2 lập và commit một hóa đơn cho ngày đó ở cửa sổ khác, trên cùng CSDL.

## 結果の見方

1. Xem `SoHoaDon` và `DoanhThu` trong bảng kết quả đầu tiên.
2. Đếm số dòng và cộng `TongTien` trong bảng kết quả thứ hai. Đối chiếu với phần đầu báo cáo và tìm mã hóa đơn NV2 vừa thêm.

## 例えば

Ví dụ dự kiến khi chạy TH4: phần đầu báo 43 hóa đơn. NV2 bán thêm 24.000 đồng và commit. Danh sách bên dưới có thể có 44 dòng, với tổng tiền cao hơn 24.000 đồng. Hóa đơn mới xuất hiện trong danh sách là dòng phantom.
