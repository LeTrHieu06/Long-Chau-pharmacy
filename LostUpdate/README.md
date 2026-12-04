# TH3 Hai nhân viên cùng bán (lost update)

Phần của Nguyên, dùng cho mục 4.3 và 6.1 của outline. Vitamin C `MH0003` tồn 10. NV1 bán 2 lọ (hóa đơn `9301`), NV2 bán 3 lọ (hóa đơn `9302`). Cả hai cùng xem tồn kho, tư vấn khách 15 giây rồi mới ghi. Bán tổng cộng 5 thì tồn kho đúng phải còn 5.

**Trạng thái: code đã viết và rà tĩnh, CHƯA chạy trên SQL Server.** Cột "Dự kiến" bên dưới suy ra từ lý thuyết. Khi chạy thật, ghi kết quả thật vào; nếu khác dự kiến thì giữ kết quả thật và giải thích.

## Các file

| File | Việc |
| --- | --- |
| `TH3_0_TaoThuTuc.sql` | Tạo 3 thủ tục bán hàng. Chạy 1 lần. |
| `TH3_1_Reset.sql` | `MH0003` về tồn 10, xóa hóa đơn `9300..9399`. Chạy trước mỗi lượt. |
| `TH3_2_KiemTra.sql` | So tồn kho thực tế với `10 - tổng số lượng trên hóa đơn đã lưu`, kết luận ĐÚNG hoặc SAI LỆCH. Chạy sau mỗi lượt. |
| `TH3_3_XemDeadlock.sql` | Lấy đồ thị deadlock từ `system_health`. Chạy sau LU02 hoặc LU03. |
| `LU0x_..._NV1_BanHang.sql`, `LU0x_..._NV2_BanHang.sql` | 7 cặp script cho 2 cửa sổ. |

Ba thủ tục chỉ khác nhau ở cách xem và cách ghi tồn kho:

| Thủ tục | Cách làm |
| --- | --- |
| `BanHang_GhiTonTheoSoDaXem` | Xem tồn kho vào biến, chờ, rồi ghi `tồn mới = số đã xem - số bán`. Mức cô lập truyền qua `@MucCoLap`. |
| `BanHang_KhoaMatHangTruocKhiBan` | Như trên, thêm `WITH (UPDLOCK)` ở câu xem tồn kho. |
| `BanHang_TruThangVaoTonKho` | Ghi bằng `UPDATE ... SET SoLuongTonKho = SoLuongTonKho - @SoLuongBan` kèm điều kiện đủ hàng. |

## Cách chạy một lượt

1. Chạy `TH3_1_Reset.sql`, thấy tồn kho 10 và 0 hóa đơn thí nghiệm.
2. Mở script NV1 và NV2 của cùng một cấu hình ở 2 cửa sổ (2 kết nối) riêng.
3. Chạy cả file NV1, rồi **trong vòng 5 giây** chạy cả file NV2.
4. Chờ cả hai cửa sổ chạy xong, chụp Results và Messages của từng cửa sổ.
5. Chạy `TH3_2_KiemTra.sql`, chụp kết quả.

Với LU05, lúc NV2 đang chờ thì chạy `utils/TheoDoiKhoa.sql` ở cửa sổ thứ ba. Với LU02 và LU03, sau khi NV2 báo lỗi 1205 thì chạy `TH3_3_XemDeadlock.sql`.

## Bảy cấu hình và kết quả dự kiến

| Mã | Cấu hình | NV1 | NV2 | Tồn cuối | Kiểm tra cuối |
| --- | --- | --- | --- | --- | --- |
| LU01 | READ COMMITTED | xem 10, ghi 8 | xem 10, ghi 7 | 7, 2 hóa đơn | SAI LỆCH |
| LU02 | REPEATABLE READ | xem 10, chờ, ghi 8 | xem 10, lỗi 1205 | 8, 1 hóa đơn | ĐÚNG |
| LU03 | SERIALIZABLE | xem 10, chờ, ghi 8 | xem 10, lỗi 1205 | 8, 1 hóa đơn | ĐÚNG |
| LU04 | SNAPSHOT | xem 10, ghi 8 | xem 10, lỗi 3960 khi ghi | 8, 1 hóa đơn | ĐÚNG |
| LU05 | READ COMMITTED + UPDLOCK | xem 10, ghi 8 | chờ ở bước xem, xem 8, ghi 5 | 5, 2 hóa đơn | ĐÚNG |
| LU06 | READ COMMITTED + trừ thẳng | xem 10, trừ 2 còn 8 | xem 10, trừ 3 còn 5 | 5, 2 hóa đơn | ĐÚNG |
| LU07 | SNAPSHOT + thử lại | xem 10, ghi 8 | lần 1 lỗi 3960, lần 2 xem 8, ghi 5 | 5, 2 hóa đơn | ĐÚNG |

Ở LU02, LU03 và LU04 kiểm tra cuối báo ĐÚNG vì tồn kho khớp với hóa đơn đã lưu, nhưng đơn của NV2 bị hủy và phải bán lại. LU05, LU06, LU07 là ba cách xử lý để cả hai đơn đều thành công.

Lost update theo định nghĩa trên lớp cần đủ ba điều kiện: hai giao tác đọc cùng giá trị ban đầu, cả hai cùng ghi, giá trị mới tính từ giá trị cũ đã đọc. UPDLOCK bỏ điều kiện thứ nhất (NV2 phải chờ mới được xem). REPEATABLE READ, SERIALIZABLE và SNAPSHOT bỏ điều kiện thứ hai bằng cách hủy một bên. Trừ thẳng bỏ điều kiện thứ ba.

## Lưu ý khi chạy

- Luôn chạy cả file, không bôi đen chạy một đoạn.
- Thủ tục chỉ được tạo trong `LongChau_Locking` vì TH3 không dùng `LongChau_RCSI`.
- Hóa đơn TH3 lấy `NgayLap` là lúc chạy. Chạy `TH3_1_Reset.sql` xong rồi mới chuyển sang tình huống khác.
- `DEADLOCK_PRIORITY LOW` chỉ đặt cho NV2 ở LU02 và LU03, để SQL Server ưu tiên hủy NV2 và kết quả các lượt giống nhau.
