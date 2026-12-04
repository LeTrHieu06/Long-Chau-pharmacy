/*
  NR02_RepeatableRead_NV2_NhapBoSungHang.sql - TH2, cấu hình NR02 (NV1 dùng REPEATABLE READ)
  Cách chạy : chạy file này trong vòng 5 giây SAU KHI đã chạy file NV1
  Dự kiến   : phải chờ tới khi NV1 COMMIT (khoảng 10 đến 12 giây) rồi mới nhập được, tồn kho sau khi nhập = 10.
              Trong lúc NV2 chờ, chạy NR02_TheoDoiKhoa.sql ở cửa sổ thứ ba
*/
USE LongChau_Locking
GO

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoSauKhiNhap INT, @MaKetQua INT

EXEC NhapBoSungHang 'MH0002', 10, @TonKhoSauKhiNhap OUTPUT, @MaKetQua OUTPUT

SELECT @TonKhoSauKhiNhap AS TonKho_SauKhiNhap,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
