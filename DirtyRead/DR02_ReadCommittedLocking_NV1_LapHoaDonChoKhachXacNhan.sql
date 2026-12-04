/*=============================================================================
  DR02_ReadCommittedLocking_NV1_LapHoaDonChoKhachXacNhan.sql
  Chạy sau khi đã tạo thủ tục TH1 trong LongChau_Locking.
  Chạy TH1_1_Reset.sql trong LongChau_Locking, rồi chạy file NV1 trước.
  Khi Messages hiện “Bắt đầu chờ khách xác nhận”, bấm chạy file NV2
  của cùng cấu hình trong một kết nối khác.
  Đối chiếu mốc giờ trong nhật ký thực thi của NV1 và NV2 để xác nhận thứ tự.
  NV1 trừ tồn về 9, chờ 15 giây, rollback rồi trả tồn tạm 9 và @MaKetQua = 2.
=============================================================================*/

USE [LongChau_Locking];

DECLARE @MaCauHinh CHAR(4) = 'DR02';
DECLARE @TenNhanVien NVARCHAR(20) = N'NV1';
DECLARE @MucCoLap VARCHAR(20) = 'READ COMMITTED';
DECLARE @RCSIKyVong BIT = 0;
DECLARE @RCSIBat BIT;
DECLARE @MaKetQua INT;
DECLARE @TonKhoTamThoi INT;

-- Đọc cấu hình mà không mở giao tác ngầm trước khi gọi thủ tục.
DECLARE @BatGiaoTacNgamDinh BIT = CASE WHEN (@@OPTIONS & 2) = 2 THEN 1 ELSE 0 END;
SET IMPLICIT_TRANSACTIONS OFF;

SELECT @RCSIBat = is_read_committed_snapshot_on
FROM sys.databases
WHERE database_id = DB_ID();

IF @BatGiaoTacNgamDinh = 1
    SET IMPLICIT_TRANSACTIONS ON;

DECLARE @LucBatDau DATETIME2(7) = SYSDATETIME();
DECLARE @ThongBaoBatDau NVARCHAR(200) = CONCAT(
    N'TH1 ', @MaCauHinh, N' [', @TenNhanVien, N' ',
    CONVERT(CHAR(12), @LucBatDau, 114),
    N'] Bắt đầu. CSDL=', DB_NAME(), N', SPID=', @@SPID,
    N', RCSI=', COALESCE(CONVERT(VARCHAR(1), @RCSIBat), '?'), N'.'
);
RAISERROR(N'%s', 0, 1, @ThongBaoBatDau) WITH NOWAIT;

IF DB_NAME() <> N'LongChau_Locking' OR @RCSIBat IS NULL OR @RCSIBat <> @RCSIKyVong
    THROW 50004, N'CSDL hoặc tùy chọn RCSI không khớp cấu hình TH1.', 1;

EXEC dbo.LapHoaDonChoKhachXacNhan
    @MaHoaDon = 9100,
    @MaMatHang = 'MH0001',
    @SoLuongBan = 1,
    @TenNhanVien = @TenNhanVien,
    @TonKhoTamThoi = @TonKhoTamThoi OUTPUT,
    @MaKetQua = @MaKetQua OUTPUT;

DECLARE @LucKetThuc DATETIME2(7) = SYSDATETIME();

SELECT @MaCauHinh AS MaCauHinh,
       @TenNhanVien AS VaiTro,
       DB_NAME() AS TenCSDL,
       @@SPID AS SPID,
       @RCSIBat AS RCSIBat,
       @MucCoLap AS MucCoLap,
       @LucBatDau AS LucBatDau,
       @LucKetThuc AS LucKetThuc,
       DATEDIFF_BIG(MILLISECOND, @LucBatDau, @LucKetThuc) AS ThoiGianChay_ms,
       @MaKetQua AS MaKetQua,
       @TonKhoTamThoi AS TonKhoTamThoi;
GO
