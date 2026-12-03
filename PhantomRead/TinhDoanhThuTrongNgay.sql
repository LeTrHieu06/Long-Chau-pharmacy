CREATE OR ALTER PROCEDURE dbo.TinhDoanhThuTrongNgay
    @NgayTongHop DATE = NULL,
    @SoHoaDon BIGINT = NULL OUTPUT,
    @DoanhThu DECIMAL(38, 0) = NULL OUTPUT
AS
BEGIN
    SET @NgayTongHop = COALESCE(@NgayTongHop, CONVERT(DATE, SYSDATETIME()));

    SELECT @SoHoaDon = COUNT_BIG(*), @DoanhThu = COALESCE(SUM(TongTien), 0)
    FROM dbo.HoaDon
    WHERE CONVERT(DATE, NgayLap) = @NgayTongHop;

    SELECT @NgayTongHop AS NgayTongHop, @SoHoaDon AS SoHoaDon, @DoanhThu AS DoanhThu;
END;
GO

DECLARE @Ngay DATE = CONVERT(DATE, SYSDATETIME());
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;

BEGIN TRY
    BEGIN TRANSACTION;

    EXEC dbo.TinhDoanhThuTrongNgay @NgayTongHop = @Ngay;
   -- この間新しいインヴォイスが加わられる
    WAITFOR DELAY '00:00:15';

    SELECT MaHoaDon, NgayLap, TongTien
    FROM dbo.HoaDon
    WHERE CONVERT(DATE, NgayLap) = @Ngay
    ORDER BY NgayLap, MaHoaDon;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
