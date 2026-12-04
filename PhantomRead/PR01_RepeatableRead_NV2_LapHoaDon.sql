-- NV2: chạy khối này trong lúc NV1 chờ 15 giây.
DECLARE @Commit BIT;
EXEC dbo.LapHoaDon
    @MaHoaDon = 9401,
    @MaMatHang = 'MH0004',
    @SoLuongBan = 2,
    @TenNhanVien = N'NV2',
    @Commit = @Commit OUTPUT;
SELECT @Commit AS DaCommit;
GO
