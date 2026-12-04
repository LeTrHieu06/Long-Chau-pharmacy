/*
  NR03_Snapshot_NV1_TraCuuTonKhoRoiKiemTraLai.sql - TH2, cấu hình NR03 (NV1 dùng SNAPSHOT)
  Cách chạy : chạy TH2_1_Reset.sql, chạy file này TRƯỚC, rồi trong vòng 5 giây chạy file NV2
  Dự kiến   : đọc lần 1 = 0, đọc lần 2 = 0: không có non-repeatable read, dù NV2 đã nhập xong
*/
USE LongChau_Locking
GO

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLanDau INT, @TonKhoLanSau INT, @MaKetQua INT

EXEC TraCuuTonKhoRoiKiemTraLai 'MH0002', 'SNAPSHOT',
     @TonKhoLanDau OUTPUT, @TonKhoLanSau OUTPUT, @MaKetQua OUTPUT

SELECT 'SNAPSHOT' AS MucCoLap_NV1,
       @TonKhoLanDau AS TonKho_LanDau,
       @TonKhoLanSau AS TonKho_LanSau,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
