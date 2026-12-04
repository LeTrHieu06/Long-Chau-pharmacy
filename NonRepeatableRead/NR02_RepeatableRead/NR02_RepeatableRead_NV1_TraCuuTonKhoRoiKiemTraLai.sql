USE LongChau_Locking
GO

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLanDau INT, @TonKhoLanSau INT, @MaKetQua INT

EXEC TraCuuTonKhoRoiKiemTraLai 'MH0002', 'REPEATABLE READ',
     @TonKhoLanDau OUTPUT, @TonKhoLanSau OUTPUT, @MaKetQua OUTPUT

SELECT 'REPEATABLE READ' AS MucCoLap_NV1,
       @TonKhoLanDau AS TonKho_LanDau,
       @TonKhoLanSau AS TonKho_LanSau,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
