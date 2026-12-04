/*
  NR01_ReadCommitted_NV2_NhapBoSungHang.sql - TH2, cấu hình NR01 (NV1 dùng READ COMMITTED)
  Cách chạy : chạy file này trong vòng 5 giây SAU KHI đã chạy file NV1
  Dự kiến   : không phải chờ, nhập xong ngay, tồn kho sau khi nhập = 10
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
