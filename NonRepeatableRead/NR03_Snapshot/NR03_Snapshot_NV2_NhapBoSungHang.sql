USE LongChau_Locking
GO

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoSauKhiNhap INT, @MaKetQua INT

EXEC NhapBoSungHang 'MH0002', 10, @TonKhoSauKhiNhap OUTPUT, @MaKetQua OUTPUT

SELECT @TonKhoSauKhiNhap AS TonKho_SauKhiNhap,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
