/*=============================================================================
  TH1_0_TaoThuTuc.sql
  Mục đích: Tạo hai thủ tục cho TH1 Hủy hóa đơn và tra cứu tồn kho.
  Chạy sau khi cài dữ liệu nền. Chọn LongChau_Locking rồi chạy toàn bộ file,
  sau đó chọn LongChau_RCSI và chạy lại cùng file. Mỗi phiên gọi thủ tục
  khi chưa có giao tác đang mở. Mã 50001 báo phiên đã có giao tác.
  Dự kiến: Với MH0001, hóa đơn 9100 và bán 1 hộp, NV1 trả tồn tạm 9,
  mã 2 và rollback sau 15 giây. NV2 tra cho khách cần 10 hộp, dự kiến đọc
  9 ở READ UNCOMMITTED, 10 ở cả hai cấu hình READ COMMITTED.
=============================================================================*/

IF DB_NAME() NOT IN (N'LongChau_Locking', N'LongChau_RCSI')
BEGIN
    RAISERROR(N'Chọn LongChau_Locking hoặc LongChau_RCSI để tạo thủ tục TH1.', 16, 1);
    -- RETURN chỉ kết thúc batch hiện tại. NOEXEC bỏ qua cả hai batch tạo thủ tục.
    SET NOEXEC ON;
END;
GO

CREATE OR ALTER PROCEDURE dbo.LapHoaDonChoKhachXacNhan
    @MaHoaDon INT,
    @MaMatHang CHAR(6),
    @SoLuongBan INT,
    @TenNhanVien NVARCHAR(20) = N'NV1',
    @TonKhoTamThoi INT OUTPUT,
    @MaKetQua INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @TonKhoTamThoi = NULL;
    SET @MaKetQua = NULL;

    IF @@TRANCOUNT > 0
    BEGIN
        SET @MaKetQua = 50001;
        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Lỗi 50001: Phiên đang có giao tác.');
        RETURN;
    END;

    SET IMPLICIT_TRANSACTIONS OFF;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    DECLARE @DonGiaBan DECIMAL(12, 0);
    DECLARE @TongTien DECIMAL(14, 0);
    DECLARE @ThongBaoBatDauCho NVARCHAR(200);

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @MaHoaDon IS NULL OR @MaHoaDon NOT BETWEEN 9100 AND 9199
           OR @SoLuongBan IS NULL OR @SoLuongBan <= 0
        BEGIN
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Bắt đầu ROLLBACK vì mã hóa đơn hoặc số lượng bán không hợp lệ.');
            ROLLBACK TRANSACTION;
            SET @MaKetQua = 1;
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Đã ROLLBACK.');
            RETURN;
        END;

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Bắt đầu trừ ', @SoLuongBan, N' hộp của ', @MaMatHang, N'.');

        UPDATE dbo.MatHang
        SET SoLuongTonKho = SoLuongTonKho - @SoLuongBan
        WHERE MaMatHang = @MaMatHang
          AND SoLuongTonKho >= @SoLuongBan;

        IF @@ROWCOUNT = 0
        BEGIN
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Bắt đầu ROLLBACK vì không tìm thấy mặt hàng hoặc tồn kho không đủ.');
            ROLLBACK TRANSACTION;
            SET @MaKetQua = 1;
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Đã ROLLBACK.');
            RETURN;
        END;

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Đã trừ tồn kho. Bắt đầu đọc tồn tạm và đơn giá trong giao tác.');

        SELECT @TonKhoTamThoi = SoLuongTonKho,
               @DonGiaBan = DonGia
        FROM dbo.MatHang
        WHERE MaMatHang = @MaMatHang;

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Đã đọc tồn tạm = ', @TonKhoTamThoi, N', đơn giá = ', @DonGiaBan, N'.');

        SET @TongTien = @SoLuongBan * @DonGiaBan;

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Bắt đầu ghi hóa đơn ', @MaHoaDon, N'.');

        -- Khóa chính của HoaDon kiểm tra trùng mã ngay cả khi hai phiên dùng cùng mã.
        INSERT INTO dbo.HoaDon (MaHoaDon, TongTien)
        VALUES (@MaHoaDon, @TongTien);

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Đã ghi hóa đơn. Bắt đầu ghi chi tiết.');

        INSERT INTO dbo.ChiTietHoaDon (MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan)
        VALUES (@MaHoaDon, @MaMatHang, @SoLuongBan, @DonGiaBan);

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Đã ghi chi tiết hóa đơn.');

        -- Hiện tín hiệu ngay trong SSMS để NV2 bắt đầu khi dữ liệu còn chưa commit.
        SET @ThongBaoBatDauCho = CONCAT(N'TH1 [', @TenNhanVien, N' ',
                                       CONVERT(CHAR(12), SYSDATETIME(), 114),
                                       N'] Bắt đầu chờ khách xác nhận trong 15 giây.');
        RAISERROR(N'%s', 0, 1, @ThongBaoBatDauCho) WITH NOWAIT;
        WAITFOR DELAY '00:00:15';

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Đã hết thời gian chờ. Khách hủy hóa đơn, bắt đầu ROLLBACK.');
        ROLLBACK TRANSACTION;
        SET @MaKetQua = 2;
        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Đã ROLLBACK. Tồn tạm trước khi hủy = ', @TonKhoTamThoi, N'.');
        RETURN;
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER();
        SET @TonKhoTamThoi = NULL;
        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Lỗi SQL Server ', @MaKetQua, N': ', ERROR_MESSAGE());

        IF @@TRANCOUNT > 0
        BEGIN
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Bắt đầu ROLLBACK do lỗi.');
            ROLLBACK TRANSACTION;
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Đã ROLLBACK.');
        END;
        RETURN;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.TraCuuTonKho
    @MaMatHang CHAR(6),
    @SoLuongKhachCan INT,
    @MucCoLap VARCHAR(20),
    @TenNhanVien NVARCHAR(20) = N'NV2',
    @TonKhoDocDuoc INT OUTPUT,
    @DuHang BIT OUTPUT,
    @MaKetQua INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @TonKhoDocDuoc = NULL;
    SET @DuHang = NULL;
    SET @MaKetQua = NULL;

    IF @@TRANCOUNT > 0
    BEGIN
        SET @MaKetQua = 50001;
        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Lỗi 50001: Phiên đang có giao tác.');
        RETURN;
    END;

    IF @MucCoLap = 'READ UNCOMMITTED'
        SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    ELSE IF @MucCoLap = 'READ COMMITTED'
        SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    ELSE
    BEGIN
        SET @MaKetQua = -1;
        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Mức cô lập không hợp lệ.');
        RETURN;
    END;

    SET IMPLICIT_TRANSACTIONS OFF;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @SoLuongKhachCan > 0
        BEGIN
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Bắt đầu đọc tồn kho ', @MaMatHang, N' ở ', @MucCoLap, N'.');

            SELECT @TonKhoDocDuoc = SoLuongTonKho
            FROM dbo.MatHang
            WHERE MaMatHang = @MaMatHang;

            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Đã đọc tồn kho = ',
                         COALESCE(CONVERT(VARCHAR(11), @TonKhoDocDuoc), 'NULL'), N'.');
        END;

        IF @TonKhoDocDuoc IS NULL
        BEGIN
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Bắt đầu ROLLBACK vì không tìm thấy mặt hàng hoặc nhu cầu không hợp lệ.');
            ROLLBACK TRANSACTION;
            SET @MaKetQua = 1;
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Đã ROLLBACK.');
            RETURN;
        END;

        SET @DuHang = CASE WHEN @TonKhoDocDuoc >= @SoLuongKhachCan THEN 1 ELSE 0 END;

        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] ', CASE WHEN @DuHang = 1 THEN N'Đủ' ELSE N'Không đủ' END,
                     N' ', @SoLuongKhachCan, N' hộp. Bắt đầu COMMIT.');
        COMMIT TRANSACTION;
        SET @MaKetQua = 0;
        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Đã COMMIT.');
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER();
        SET @TonKhoDocDuoc = NULL;
        SET @DuHang = NULL;
        PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                     N'] Lỗi SQL Server ', @MaKetQua, N': ', ERROR_MESSAGE());

        IF @@TRANCOUNT > 0
        BEGIN
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Bắt đầu ROLLBACK do lỗi.');
            ROLLBACK TRANSACTION;
            PRINT CONCAT(N'TH1 [', @TenNhanVien, N' ', CONVERT(CHAR(12), SYSDATETIME(), 114),
                         N'] Đã ROLLBACK.');
        END;
        RETURN;
    END CATCH;
END;
GO

SET NOEXEC OFF;
GO
