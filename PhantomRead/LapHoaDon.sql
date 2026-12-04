USE LongChau_Locking;
GO

CREATE OR ALTER PROCEDURE dbo.LapHoaDon
    @MaHoaDon INT,
    @MaMatHang CHAR(6),
    @SoLuongBan INT,
    @TenNhanVien NVARCHAR(20),
    @NgayLap DATETIME2(0),   -- ngày giờ lập hóa đơn, để hóa đơn rơi vào đúng ngày NV1 đang tổng hợp
    @Commit BIT OUTPUT
AS
BEGIN
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

    SET @Commit = 0;

    DECLARE @TongTien DECIMAL(14, 0);
    DECLARE @DonGiaBan DECIMAL(12, 0);

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @MaHoaDon IS NULL
           OR @NgayLap IS NULL
           OR @SoLuongBan IS NULL
           OR @SoLuongBan <= 0
        BEGIN
            PRINT N'Hóa đơn không hợp lệ';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        UPDATE dbo.MatHang
        SET SoLuongTonKho = SoLuongTonKho - @SoLuongBan,
            @DonGiaBan = DonGia
        WHERE MaMatHang = @MaMatHang
          AND SoLuongTonKho >= @SoLuongBan;

        IF @@ROWCOUNT = 0
        BEGIN
            PRINT N'Không tìm thấy mặt hàng hoặc không đủ tồn kho.';
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        SET @TongTien = @SoLuongBan * @DonGiaBan;

        PRINT CONCAT(N'[', @TenNhanVien, N' ', CONVERT(VARCHAR(12), SYSDATETIME(), 114),
                     N'] Bắt đầu ghi hóa đơn ', @MaHoaDon);

        INSERT INTO dbo.HoaDon (MaHoaDon, NgayLap, TongTien)
        VALUES (@MaHoaDon, @NgayLap, @TongTien);

        PRINT CONCAT(N'[', @TenNhanVien, N' ', CONVERT(VARCHAR(12), SYSDATETIME(), 114),
                     N'] Đã ghi hóa đơn ', @MaHoaDon);

        INSERT INTO dbo.ChiTietHoaDon (MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan)
        VALUES (@MaHoaDon, @MaMatHang, @SoLuongBan, @DonGiaBan);

        COMMIT TRANSACTION;

        SET @Commit = 1;

        PRINT N'COMMIT';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;

        PRINT CONCAT(N'[', @TenNhanVien, N' ', CONVERT(VARCHAR(12), SYSDATETIME(), 114),
                     N'] Lỗi ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());

        RETURN;
    END CATCH;
END;
GO
