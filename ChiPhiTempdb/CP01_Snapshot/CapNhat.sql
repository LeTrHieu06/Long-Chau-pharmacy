-- Đo tempdb, Người cập nhật giá: tăng rồi giảm giá 500 lượt. Chạy ngay sau BaoCao. Dự kiến xong vài giây.
USE LongChau_Locking
GO

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @MaKetQua INT

EXEC DieuChinhGiaHangLoat 500, @MaKetQua OUTPUT

SELECT @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
