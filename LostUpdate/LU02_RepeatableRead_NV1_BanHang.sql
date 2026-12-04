-- LU02 - REPEATABLE READ - Cửa sổ NV1: bán 2 lọ MH0003, hóa đơn 9301
-- Trước lượt thử chạy TH3_1_Reset.sql. Chạy cửa sổ này TRƯỚC, rồi trong vòng 5 giây chạy cửa sổ NV2.
-- Dự kiến: xem 10 và giữ khóa S; tới bước ghi phải chờ vì NV2 cũng đang giữ khóa S.
-- Khi NV2 bị hủy vì deadlock thì NV1 ghi được 8, MaKetQua = 0. Chạy lâu hơn 15 giây vài giây.

USE LongChau_Locking
GO

-- Nếu lần chạy trước bị dừng giữa chừng mà giao tác còn mở thì hủy nó đi
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLucXem INT, @TonKhoSauKhiBan INT, @MaKetQua INT

EXEC BanHang_GhiTonTheoSoDaXem
     @MaHoaDon = 9301,
     @MaMatHang = 'MH0003',
     @SoLuongBan = 2,
     @MucCoLap = 'REPEATABLE READ',
     @TenNhanVien = N'NV1',
     @TonKhoLucXem = @TonKhoLucXem OUTPUT,
     @TonKhoSauKhiBan = @TonKhoSauKhiBan OUTPUT,
     @MaKetQua = @MaKetQua OUTPUT

SELECT N'NV1' AS NhanVien,
       @@SPID AS MaPhien,
       @TonKhoLucXem AS TonKho_LucXem,
       @TonKhoSauKhiBan AS TonKho_SauKhiBan,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
