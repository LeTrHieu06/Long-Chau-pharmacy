# Chạy thử TH1 Hủy hóa đơn

NV1 lập hóa đơn `9100` cho một hộp `MH0001`, đưa tồn kho tạm thời từ 10 xuống 9, chờ 15 giây rồi rollback vì khách hủy. NV2 tra cứu cùng mặt hàng để tư vấn một khách cần 10 hộp. Kết quả dùng cho mục 4.1 về dirty read và mục 5.3 về `READ COMMITTED` dùng khóa và RCSI.

## Môi trường

Dùng SQL Server 2019 hoặc 2022 trên instance thử nghiệm có thể mở ít nhất ba kết nối. SSMS thuận tiện để chạy song song, xem Messages và chụp bằng chứng. Kết quả kiểm tra môi trường cho thấy container SQL Server cũ đang dừng và Windows chưa có `sqlcmd` trên PATH. Khi cần chạy trên máy này, có thể dùng container SQL Server 2022 Developer riêng và chạy `sqlcmd` bên trong container. Mỗi cửa sổ SSMS hoặc mỗi tiến trình `sqlcmd` phải là một kết nối riêng đến cùng instance.

1. Chạy [00_KiemTraMoiTruong.sql](../ChuanBi_CSDL_DuLieuNen/00_KiemTraMoiTruong.sql) để ghi phiên bản, edition và kiểm tra hai CSDL. Tài khoản chạy demo cần quyền tạo hoặc sửa thủ tục trong `dbo`, thực thi thủ tục và truy cập dữ liệu cho reset, kiểm tra cuối.
2. Với instance thử nghiệm mới, chạy lần lượt [01_TaoCSDL_VaBang.sql](../ChuanBi_CSDL_DuLieuNen/01_TaoCSDL_VaBang.sql), [02_ThemDuLieu.sql](../ChuanBi_CSDL_DuLieuNen/02_ThemDuLieu.sql) và [03_KiemTraSauCaiDat.sql](../ChuanBi_CSDL_DuLieuNen/03_KiemTraSauCaiDat.sql). Nếu hai CSDL đã có dữ liệu dùng chung, bắt đầu bằng file `03`. File `01` có thể xóa và tạo lại hai CSDL, còn file `02` xóa dữ liệu bảng trước khi nạp lại. Xác nhận đang ở instance thử nghiệm riêng trước khi dùng hai file này để cài lại.
3. Xác nhận `LongChau_Locking` có `RCSI_Bat = 0`, `LongChau_RCSI` có `RCSI_Bat = 1`, và `MH0001` tồn 10 trong mỗi CSDL. Có thể chọn từng CSDL rồi chạy `SELECT SoLuongTonKho FROM dbo.MatHang WHERE MaMatHang = 'MH0001';`.
4. Tài khoản ở cửa sổ theo dõi khóa cần quyền xem các phiên khác. Quyền tương ứng là `VIEW SERVER STATE` trên SQL Server 2019 hoặc `VIEW SERVER PERFORMANCE STATE` trên SQL Server 2022. [Microsoft Learn về yêu cầu đang chạy](https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-objects/sys-dm-exec-requests-transact-sql?view=sql-server-ver16#permissions), [Microsoft Learn về khóa giao tác](https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-objects/sys-dm-tran-locks-transact-sql?view=sql-server-ver16#permissions)

## Cài thủ tục và chạy từng lượt

1. Chọn `LongChau_Locking` trong cửa sổ cài đặt rồi bấm F5 để chạy toàn bộ [TH1_0_TaoThuTuc.sql](TH1_0_TaoThuTuc.sql), gồm các batch phân cách bằng `GO`. Chọn `LongChau_RCSI` rồi chạy lại cùng file.
2. Trước mỗi lượt, chọn CSDL theo bảng và chạy [TH1_1_Reset.sql](TH1_1_Reset.sql) khi cả hai phiên của lượt trước đã kết thúc. Hai file NV1/NV2 tự chọn CSDL. File reset, kiểm tra cuối và theo dõi khóa dùng CSDL hiện hành của cửa sổ.
3. Mở file NV1 và NV2 tương ứng ở hai kết nối riêng. Chạy NV1 trước. Khi Messages của NV1 hiện **Bắt đầu chờ khách xác nhận**, chạy NV2 ngay trong khoảng chờ 15 giây. Dùng dấu thời gian trong Messages để đối chiếu thứ tự, vì các dòng `PRINT` có thể hiện muộn.
4. Với DR02, trong lúc NV2 đang chờ, chạy [TheoDoiKhoa.sql](../utils/TheoDoiKhoa.sql) ở kết nối thứ ba trên `LongChau_Locking`. Đối chiếu `PhienDangCho` với SPID của NV2 và `PhienDangChan` với SPID của NV1. Lưu loại chờ và thời gian chờ tại thời điểm lấy mẫu. Cột `ThoiGianChay_ms` trong kết quả NV2 đo cả lần gọi.
5. Chờ NV1 và NV2 kết thúc rồi chạy [TH1_2_KiemTra.sql](TH1_2_KiemTra.sql) trên CSDL của lượt đó. Lưu kết quả trước khi reset lượt tiếp theo. Mỗi cấu hình chạy hai lượt để đối chiếu khả năng lặp lại.

| Cấu hình | CSDL và mức cô lập của NV2 | File phiên | Kỳ vọng |
| --- | --- | --- | --- |
| DR01 | `LongChau_Locking`, `READ UNCOMMITTED` | [NV1](DR01_ReadUncommitted_NV1_LapHoaDonChoKhachXacNhan.sql) · [NV2](DR01_ReadUncommitted_NV2_TraCuuTonKho.sql) | Đọc tồn 9 trong lúc NV1 chờ, `DuHang = 0` |
| DR02 | `LongChau_Locking`, `READ COMMITTED` | [NV1](DR02_ReadCommittedLocking_NV1_LapHoaDonChoKhachXacNhan.sql) · [NV2](DR02_ReadCommittedLocking_NV2_TraCuuTonKho.sql) | Chờ khóa ghi đến khi NV1 rollback rồi đọc tồn 10, `DuHang = 1` |
| DR03 | `LongChau_RCSI`, `READ COMMITTED` | [NV1](DR03_ReadCommittedRCSI_NV1_LapHoaDonChoKhachXacNhan.sql) · [NV2](DR03_ReadCommittedRCSI_NV2_TraCuuTonKho.sql) | Đọc phiên bản đã commit là 10 trong lúc NV1 chờ, `DuHang = 1` |

Ở cả ba cấu hình, NV1 dự kiến trả tồn tạm 9 và mã 2 vì khách hủy. NV2 trả mã 0 khi tra cứu thành công. Kiểm tra cuối dự kiến đạt với tồn 10, không còn hóa đơn hoặc dòng chi tiết trong khoảng `9100–9199`.

## Phạm vi xác minh

- **Từ mã nguồn và byte file.** Đã đối chiếu lược đồ, kiểu tham số và `OUTPUT`, ranh giới các batch `GO`, kiểm tra CSDL/RCSI, phạm vi reset theo khóa ngoại, đường đi của mã kết quả và giao tác. Chín file SQL trong `DirtyRead/` có UTF-8 BOM và CRLF. DR02 và DR03 gọi cùng một thủ tục NV2 với cùng đối số và cùng câu đọc không có gợi ý khóa.
- **Trên SQL Server thử nghiệm riêng.** Kiểm tra nhanh việc cài lại, chạy từng cặp, quan sát blocking ở DR02 và kiểm tra cuối. Kiểm tra này dùng để xác nhận script sau khi rà mã.
- **Trên instance dùng để demo.** Ghi cấu hình thật, chạy đủ sáu lượt và lưu Results, Messages, SPID, giá trị đọc, kết quả tư vấn, kiểm tra cuối và bằng chứng khóa ở DR02. Nếu một lượt thiếu bằng chứng chờ hoặc NV2 chạy ngoài khoảng chờ của NV1, ghi nhận và chạy lại từ bước reset.
