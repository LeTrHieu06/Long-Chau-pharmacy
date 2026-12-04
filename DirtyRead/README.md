# Bàn giao TH1 Hủy hóa đơn

Phần TH1 của Nhật Minh đã hoàn thành để Nguyên tích hợp vào mục 4.1 **Dirty read** và mục 5.3 **READ COMMITTED dùng khóa và RCSI**. NV1 lập hóa đơn `9100` cho một hộp `MH0001`, đưa tồn tạm từ 10 xuống 9, chờ 15 giây rồi rollback vì khách hủy. NV2 tra cứu cùng mặt hàng để tư vấn khách cần 10 hộp.

## Môi trường và dữ liệu

- Sáu lượt ngày 04/12/2026 chạy trên cùng một instance Docker riêng, SQL Server 2022 Developer Edition 64 bit, bản `16.0.4230.2`, trên Ubuntu 22.04.5 LTS. NV1, NV2 và phiên theo dõi khóa dùng các kết nối `sqlcmd` độc lập. [Nhật ký môi trường, cấu hình và cài thủ tục](test-runs/moi-truong.txt)
- Mỗi CSDL có 100 mặt hàng, 2.436 hóa đơn và 4.872 dòng chi tiết. Đây là dữ liệu giả lập dùng chung của nhóm. Danh mục mặt hàng được soạn có hỗ trợ AI, còn hóa đơn lịch sử được sinh theo công thức cố định. Hai CSDL bắt đầu với cùng dữ liệu và `MH0001` tồn 10. [Script dữ liệu nền](../ChuanBi_CSDL_DuLieuNen/02_ThemDuLieu.sql)
- Phép thử đo một câu tra cứu tồn kho trên một mặt hàng với hai phiên nghiệp vụ. Các thời lượng phản ánh nhịp chạy và cấu hình của instance thử nghiệm này. **Chưa xác nhận trên máy trình diễn của Nguyên hoặc SQL Server 2019.**

## Chuẩn bị và cài thủ tục

1. Trên instance thử nghiệm, chạy [00_KiemTraMoiTruong.sql](../ChuanBi_CSDL_DuLieuNen/00_KiemTraMoiTruong.sql) để xem phiên bản, edition và CSDL hiện có. Khi hai CSDL đã được cài, dùng [03_KiemTraSauCaiDat.sql](../ChuanBi_CSDL_DuLieuNen/03_KiemTraSauCaiDat.sql) để đối chiếu cấu hình và dữ liệu. Với instance thử nghiệm mới, chạy lần lượt [01_TaoCSDL_VaBang.sql](../ChuanBi_CSDL_DuLieuNen/01_TaoCSDL_VaBang.sql), [02_ThemDuLieu.sql](../ChuanBi_CSDL_DuLieuNen/02_ThemDuLieu.sql) và file `03`. File `01` có thể xóa và tạo lại hai CSDL. File `02` xóa dữ liệu bảng trước khi nạp lại.
2. Chọn `LongChau_Locking` và chạy toàn bộ [TH1_0_TaoThuTuc.sql](TH1_0_TaoThuTuc.sql), gồm các batch ngăn bằng `GO`. Chọn `LongChau_RCSI` rồi chạy lại cùng file. Hai thủ tục được cài là `dbo.LapHoaDonChoKhachXacNhan` và `dbo.TraCuuTonKho`. Tài khoản cài cần quyền tạo hoặc sửa thủ tục trong `dbo`. Tài khoản demo cần quyền thực thi thủ tục và quyền đọc, cập nhật hoặc xóa theo các script reset, kiểm tra.
3. Với cửa sổ theo dõi khóa, xác nhận tài khoản xem được các phiên khác. Quyền tương ứng là `VIEW SERVER PERFORMANCE STATE` cho SQL Server 2022 và `VIEW SERVER STATE` cho SQL Server 2019. Trong thí nghiệm, quyền tương ứng trên SQL Server 2022 đã được xác nhận qua `HAS_PERMS_BY_NAME`. [Microsoft Learn về yêu cầu đang chạy](https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-objects/sys-dm-exec-requests-transact-sql?view=sql-server-ver16#permissions) · [Microsoft Learn về khóa giao tác](https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-objects/sys-dm-tran-locks-transact-sql?view=sql-server-ver16#permissions)

Kiểm tra RCSI và quyền dùng mức cô lập `SNAPSHOT` qua hai cột khác nhau trong `sys.databases`. Kết quả đã đo là `LongChau_Locking` có RCSI `0` và snapshot `ON`, còn `LongChau_RCSI` có RCSI `1` và snapshot `OFF`. Chọn từng CSDL và kiểm tra `MH0001` có `SoLuongTonKho = 10` trước lượt đầu. [Microsoft Learn về sys.databases](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-databases-transact-sql?view=sql-server-ver16)

~~~sql
SELECT name AS TenCSDL,
       is_read_committed_snapshot_on AS RCSIBat,
       snapshot_isolation_state_desc AS ChoPhepSnapshot
FROM sys.databases
WHERE name IN (N'LongChau_Locking', N'LongChau_RCSI');
~~~

## Thứ tự chạy từng lượt

| Cấu hình | CSDL | Mức cô lập NV2 | Script phiên |
| --- | --- | --- | --- |
| DR01 | `LongChau_Locking`, RCSI tắt | `READ UNCOMMITTED` | [NV1](DR01_ReadUncommitted_NV1_LapHoaDonChoKhachXacNhan.sql) · [NV2](DR01_ReadUncommitted_NV2_TraCuuTonKho.sql) |
| DR02 | `LongChau_Locking`, RCSI tắt | `READ COMMITTED` | [NV1](DR02_ReadCommittedLocking_NV1_LapHoaDonChoKhachXacNhan.sql) · [NV2](DR02_ReadCommittedLocking_NV2_TraCuuTonKho.sql) |
| DR03 | `LongChau_RCSI`, RCSI bật | `READ COMMITTED` | [NV1](DR03_ReadCommittedRCSI_NV1_LapHoaDonChoKhachXacNhan.sql) · [NV2](DR03_ReadCommittedRCSI_NV2_TraCuuTonKho.sql) |

1. Trong SSMS, mở kết nối riêng cho NV1 và NV2, rồi đối chiếu hai SPID trên Messages. Trước mỗi lượt, chọn CSDL theo bảng và chạy [TH1_1_Reset.sql](TH1_1_Reset.sql) khi các phiên của lượt trước đã xong. Reset xóa chi tiết trước hóa đơn trong khoảng `9100–9199`, rồi đặt tồn `MH0001` về 10 trong cùng giao tác.
2. Chạy NV1 trước. Sau khi Messages hiện **Bắt đầu chờ khách xác nhận**, chạy NV2 trong khoảng 2–3 giây. Hai script phiên tự chọn CSDL và xác minh RCSI. Dùng mốc giờ trong Messages để đối chiếu trình tự vì các dòng `PRINT` có thể hiện muộn.
3. Ở DR02, trong lúc NV2 đang chờ, chạy [TheoDoiKhoa.sql](../utils/TheoDoiKhoa.sql) từ kết nối thứ ba trên `LongChau_Locking`. Lấy `PhienDangCho`, `PhienDangChan`, `LoaiCho`, `ThoiGianCho_ms` và các dòng khóa tương ứng. Nếu bỏ lỡ mẫu, chờ hai phiên kết thúc, chạy kiểm tra cuối rồi reset và chạy lại.
4. Khi hai phiên đã xong, chạy [TH1_2_KiemTra.sql](TH1_2_KiemTra.sql) trong CSDL của lượt đó. Lưu Results và Messages trước khi reset lượt tiếp theo. Chạy hai lượt mỗi cấu hình.

## Kết quả sáu lượt

| Lượt | Cấu hình NV2 | Giả thuyết | Kỳ vọng | Quan sát | NV2 chạy (ms) | Tồn / hóa đơn / chi tiết cuối | Bằng chứng |
| --- | --- | --- | --- | --- | ---: | --- | --- |
| DR01 01 | RU, RCSI tắt | NV2 có thể đọc dữ liệu chưa commit | Đọc 9 trong lúc NV1 chờ | Đọc 9 trước rollback, tư vấn thiếu | 8 | 10 / 0 / 0 | [Nhật ký](test-runs/dr-01/luot-01.txt) |
| DR01 02 | RU, RCSI tắt | NV2 có thể đọc dữ liệu chưa commit | Đọc 9 trong lúc NV1 chờ | Đọc 9 trước rollback, tư vấn thiếu | 0 | 10 / 0 / 0 | [Nhật ký](test-runs/dr-01/luot-02.txt) |
| DR02 01 | RC, RCSI tắt | Khóa ghi của NV1 chặn câu đọc | Chờ rollback rồi đọc 10 | `LCK_M_S`, đọc 10, tư vấn đủ | 12639 | 10 / 0 / 0 | [Nhật ký và DMV](test-runs/dr-02/luot-01.txt) |
| DR02 02 | RC, RCSI tắt | Khóa ghi của NV1 chặn câu đọc | Chờ rollback rồi đọc 10 | `LCK_M_S`, đọc 10, tư vấn đủ | 12556 | 10 / 0 / 0 | [Nhật ký và DMV](test-runs/dr-02/luot-02.txt) |
| DR03 01 | RC, RCSI bật | Phiên bản đã commit cho phép đọc trong khi NV1 đang giữ khóa ghi | Đọc 10 trong lúc NV1 chờ | Đọc 10 trước rollback, tư vấn đủ | 4 | 10 / 0 / 0 | [Nhật ký](test-runs/dr-03/luot-01.txt) |
| DR03 02 | RC, RCSI bật | Phiên bản đã commit cho phép đọc trong khi NV1 đang giữ khóa ghi | Đọc 10 trong lúc NV1 chờ | Đọc 10 trước rollback, tư vấn đủ | 0 | 10 / 0 / 0 | [Nhật ký](test-runs/dr-03/luot-02.txt) |

RU là `READ UNCOMMITTED`, RC là `READ COMMITTED`. Cả sáu lượt có `MaKetQua = 2` ở NV1 vì khách hủy hóa đơn và `MaKetQua = 0` ở NV2 vì tra cứu thành công. Giá trị 0 ms cho biết hai mốc đo rơi trong cùng mili giây. Không ghi nhận lỗi SQL hay sai lệch so với kỳ vọng. [Bảng SPID, mốc giờ và mẫu DMV](test-runs/README.md)

## Đoạn dùng cho báo cáo

### Mục 4.1 Dirty read

Ở cả hai lượt DR01, NV2 dùng `READ UNCOMMITTED` và đọc tồn `MH0001` bằng 9 trong lúc giao tác của NV1 đang chờ khách xác nhận. NV2 dựa vào giá trị chưa commit đó để tư vấn rằng nhà thuốc thiếu hàng cho đơn 10 hộp. Khi khách của NV1 hủy, rollback đưa tồn kho về 10 và xóa tác động của hóa đơn thử nghiệm. Đây là dirty read vì phép đọc đã sử dụng một thay đổi chưa commit và sau đó bị hoàn tác. Tồn cuối 10 xác nhận rollback đã khôi phục dữ liệu. [Bằng chứng DR01 lượt 1](test-runs/dr-01/luot-01.txt) · [Microsoft Learn về READ UNCOMMITTED](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-transaction-isolation-level-transact-sql?view=sql-server-ver16#read-uncommitted)

### Mục 5.3 READ COMMITTED dùng khóa và RCSI

DR02 và DR03 dùng cùng thủ tục, cùng câu đọc và cùng mức `READ COMMITTED`. Cả hai đều trả tồn đúng là 10. Với RCSI tắt ở DR02, NV2 chờ khóa ghi của NV1 được giải phóng khi rollback. Thời lượng cả lần gọi là 12.639 ms và 12.556 ms. Với RCSI bật ở DR03, SQL Server dùng phiên bản phản ánh dữ liệu đã commit tại đầu từng câu lệnh, nên NV2 đọc được 10 trước rollback trong cả hai lượt. Trong phép tra cứu này, RCSI giữ được kết quả đúng và tránh thời gian chờ khóa ghi giữa hai phiên. Mức cô lập `SNAPSHOT` dùng một ảnh nhất quán cho cả giao tác, xác lập khi giao tác bắt đầu truy cập dữ liệu, và cần `ALLOW_SNAPSHOT_ISOLATION`. [Bằng chứng đối chiếu hai cấu hình](test-runs/README.md) · [Microsoft Learn về các mức cô lập](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-transaction-isolation-level-transact-sql?view=sql-server-ver16)

## Vấn đáp

- **Vì sao NV2 chờ ở DR02 và biết phiên nào chặn?** NV2 xin khóa dùng chung `S` trên một khóa của `MatHang.PK_MatHang` mà NV1 đang giữ khóa độc quyền `X`. DMV ghi `LCK_M_S`, `S/WAIT` và `X/GRANT`. Cặp SPID chờ → chặn là `75 → 66` ở lượt 1 và `66 → 75` ở lượt 2. Hai mẫu ghi thời gian chờ tích lũy lúc đo là 1.456 ms và 1.376 ms. Cột `ThoiGianChay_ms` đo toàn bộ lần gọi NV2. [Mẫu lượt 1](test-runs/dr-02/luot-01.txt) · [Mẫu lượt 2](test-runs/dr-02/luot-02.txt)
- **Chứng minh NV2 đọc xong trước rollback ở DR03 thế nào?** So dòng **Đã đọc tồn kho = 10** của NV2 với dòng **bắt đầu ROLLBACK** của NV1 trong cùng lượt. Theo giờ Việt Nam, lượt 1 là 11:25:14.954 và 11:25:27.722. Lượt 2 là 11:25:30.971 và 11:25:43.651. File nhật ký giữ giờ UTC của SQL Server. [Bảng thời gian](test-runs/README.md#thứ-tự-đọc-và-rollback)
- **Thủ tục NV1 ghi và trả kết quả thế nào?** `UPDATE` theo mã mặt hàng có điều kiện đủ tồn. Ghi hóa đơn và chi tiết trong cùng giao tác với tổng tiền bằng số lượng nhân đơn giá. NV1 gán tồn tạm vào biến `@TonKhoTamThoi OUTPUT` trước khi chờ. `RAISERROR` mức thông tin với `WITH NOWAIT` báo thời điểm chạy NV2 ngay trước `WAITFOR`. Rollback hoàn tác thay đổi trong bảng. Biến vẫn giữ 9 để trả cho script gọi cùng mã 2. [Hai thủ tục TH1](TH1_0_TaoThuTuc.sql)
- **NV2 và các nhánh lỗi kết thúc ra sao?** NV2 đặt mức cô lập trước `BEGIN TRANSACTION`, đọc tồn, trả `@TonKhoDocDuoc OUTPUT` và `@DuHang OUTPUT`. Mã 0 báo giao tác đọc đã commit, còn `DuHang` cho biết khách có đủ hàng. Tham số được khai báo `OUTPUT` ở thủ tục và truyền kèm `OUTPUT` tại lệnh `EXEC` để script nhận giá trị. Sai dữ liệu nghiệp vụ trả mã 1 sau rollback. Sai mức cô lập trả mã -1 trước khi mở giao tác. Phiên đã có giao tác trả mã 50001 để bên gọi tự quản lý giao tác của mình. Trong `CATCH`, thủ tục trả mã lỗi SQL Server, xóa giá trị kết quả dở dang và chỉ rollback khi `@@TRANCOUNT > 0`. [Ví dụ script gọi NV2](DR02_ReadCommittedLocking_NV2_TraCuuTonKho.sql)

## Thành phần bàn giao

- **9 file SQL** gồm [file tạo hai thủ tục](TH1_0_TaoThuTuc.sql), [reset](TH1_1_Reset.sql), [kiểm tra cuối](TH1_2_KiemTra.sql) và sáu script phiên trong bảng cấu hình. Script theo dõi khóa nằm ở [utils/TheoDoiKhoa.sql](../utils/TheoDoiKhoa.sql).
- **Hướng dẫn** là README này. **Bằng chứng** trong [test-runs](test-runs/README.md) gồm nhật ký môi trường, sáu lượt đã chạy và hai mẫu blocking của DR02, đủ để đối chiếu các mục 4.1 và 5.3.
