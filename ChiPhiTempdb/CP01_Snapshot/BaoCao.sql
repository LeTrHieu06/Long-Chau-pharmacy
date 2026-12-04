-- Đo tempdb, Quản lý: báo cáo SNAPSHOT ~60 giây. Chạy trước CapNhat. Dự kiến 2 lần đọc bằng nhau.
USE LongChau_Locking
GO

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TongGiaLanDau DECIMAL(14,0), @TongGiaLanSau DECIMAL(14,0), @MaKetQua INT

EXEC LapBaoCaoBangGia @TongGiaLanDau OUTPUT, @TongGiaLanSau OUTPUT, @MaKetQua OUTPUT

SELECT @TongGiaLanDau AS TongGia_LanDau,
       @TongGiaLanSau AS TongGia_LanSau,
       @MaKetQua      AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
