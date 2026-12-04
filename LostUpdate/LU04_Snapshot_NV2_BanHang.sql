-- LU04 - SNAPSHOT - Cửa sổ NV2: bán 3 lọ MH0003, hóa đơn 9302
-- Trước lượt thử chạy TH3_1_Reset.sql. Chạy cửa sổ này trong vòng 5 giây SAU KHI đã chạy cửa sổ NV1.
-- Dự kiến: xem 10 (ảnh dữ liệu lúc giao tác bắt đầu); tới bước ghi thì dòng MH0003 đã bị NV1
-- sửa và COMMIT sau lúc NV2 bắt đầu, nên NV2 bị hủy: MaKetQua = 3960, TonKho_SauKhiBan = NULL.
-- Kiểm tra cuối: tồn 8, 1 hóa đơn -> ĐÚNG.

USE LongChau_Locking
GO

-- Nếu lần chạy trước bị dừng giữa chừng mà giao tác còn mở thì hủy nó đi
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLucXem INT, @TonKhoSauKhiBan INT, @MaKetQua INT

EXEC BanHang_GhiTonTheoSoDaXem
     @MaHoaDon = 9302,
     @MaMatHang = 'MH0003',
     @SoLuongBan = 3,
     @MucCoLap = 'SNAPSHOT',
     @TenNhanVien = N'NV2',
     @TonKhoLucXem = @TonKhoLucXem OUTPUT,
     @TonKhoSauKhiBan = @TonKhoSauKhiBan OUTPUT,
     @MaKetQua = @MaKetQua OUTPUT

SELECT N'NV2' AS NhanVien,
       @@SPID AS MaPhien,
       @TonKhoLucXem AS TonKho_LucXem,
       @TonKhoSauKhiBan AS TonKho_SauKhiBan,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
