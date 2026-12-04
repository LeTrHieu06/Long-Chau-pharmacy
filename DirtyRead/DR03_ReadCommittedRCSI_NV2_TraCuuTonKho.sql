/*=============================================================================
  DR03_ReadCommittedRCSI_NV2_TraCuuTonKho.sql
  Chạy sau khi đã tạo thủ tục TH1 trong LongChau_RCSI.
  Mở file này trong kết nối riêng với NV1. Chạy sau khi NV1 đã trừ tồn
  và Messages của NV1 hiện “Bắt đầu chờ khách xác nhận”.
  Đối chiếu mốc giờ trong nhật ký thực thi của NV1 và NV2 để xác nhận thứ tự.
  NV2 đọc phiên bản đã commit là 10 trong lúc NV1 chờ, trả @DuHang = 1 và @MaKetQua = 0.
=============================================================================*/

USE [LongChau_RCSI];

DECLARE @MaCauHinh CHAR(4) = 'DR03';
DECLARE @TenNhanVien NVARCHAR(20) = N'NV2';
DECLARE @MucCoLap VARCHAR(20) = 'READ COMMITTED';
DECLARE @RCSIKyVong BIT = 1;
DECLARE @RCSIBat BIT;
DECLARE @MaKetQua INT;
DECLARE @TonKhoDocDuoc INT;
DECLARE @DuHang BIT;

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

IF DB_NAME() <> N'LongChau_RCSI' OR @RCSIBat IS NULL OR @RCSIBat <> @RCSIKyVong
    THROW 50004, N'CSDL hoặc tùy chọn RCSI không khớp cấu hình TH1.', 1;

EXEC dbo.TraCuuTonKho
    @MaMatHang = 'MH0001',
    @SoLuongKhachCan = 10,
    @MucCoLap = @MucCoLap,
    @TenNhanVien = @TenNhanVien,
    @TonKhoDocDuoc = @TonKhoDocDuoc OUTPUT,
    @DuHang = @DuHang OUTPUT,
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
       @TonKhoDocDuoc AS TonKhoDocDuoc,
       @DuHang AS DuHang;
GO
