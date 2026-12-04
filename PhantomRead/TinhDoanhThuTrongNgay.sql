USE LongChau_Locking;
GO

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
