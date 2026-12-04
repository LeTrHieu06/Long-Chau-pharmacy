-- Đo tempdb: tạo thủ tục báo cáo SNAPSHOT và cập nhật giá hàng loạt. Chạy 1 lần.
USE LongChau_Locking
GO

-- Quản lý lập báo cáo bảng giá: giữ giao tác SNAPSHOT mở khoảng 60 giây
CREATE OR ALTER PROCEDURE LapBaoCaoBangGia
    @TongGiaLanDau DECIMAL(14,0) OUTPUT,
    @TongGiaLanSau DECIMAL(14,0) OUTPUT,
    @MaKetQua      INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    SET @MaKetQua = 0
    SET TRANSACTION ISOLATION LEVEL SNAPSHOT

    BEGIN TRANSACTION
    BEGIN TRY
        -- Đọc lần 1
        SELECT @TongGiaLanDau = SUM(DonGia) FROM MatHang
        PRINT N'[BaoCao ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Tổng giá lần 1 = '
              + CAST(@TongGiaLanDau AS VARCHAR(20))

        WAITFOR DELAY '00:00:30'

        -- Đọc lần 2
        SELECT @TongGiaLanSau = SUM(DonGia) FROM MatHang
        PRINT N'[BaoCao ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Tổng giá lần 2 = '
              + CAST(@TongGiaLanSau AS VARCHAR(20))

        WAITFOR DELAY '00:00:30'
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()
        PRINT N'[BaoCao] LỖI: ' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
        RETURN
    END CATCH

    COMMIT TRANSACTION
    PRINT N'[BaoCao ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] COMMIT'
END
GO

-- Điều chỉnh giá hàng loạt: mỗi lượt tăng rồi giảm cùng mức (giá cuối không đổi)
-- Mỗi lượt là 1 giao tác riêng, vì mỗi giao tác chỉ sinh 1 phiên bản cũ cho mỗi dòng
CREATE OR ALTER PROCEDURE DieuChinhGiaHangLoat
    @SoLuot   INT,
    @MaKetQua INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    SET @MaKetQua = 0
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED

    DECLARE @LuotThu INT = 1

    PRINT N'[CapNhat ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Bắt đầu '
          + CAST(@SoLuot AS VARCHAR(10)) + N' lượt'

    BEGIN TRY
        WHILE @LuotThu <= @SoLuot
        BEGIN
            BEGIN TRANSACTION
            UPDATE MatHang SET DonGia = DonGia + 1000
            UPDATE MatHang SET DonGia = DonGia - 1000
            COMMIT TRANSACTION
            SET @LuotThu = @LuotThu + 1
        END
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()
        PRINT N'[CapNhat] LỖI: ' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
        RETURN
    END CATCH

    PRINT N'[CapNhat ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Xong '
          + CAST(@SoLuot AS VARCHAR(10)) + N' lượt'
END
GO
