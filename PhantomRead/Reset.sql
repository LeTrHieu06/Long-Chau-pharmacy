-- Chạy giữa hai lượt TH4, sau khi NV1 và NV2 đã kết thúc.
DECLARE @MaHoaDonThuNghiem INT = 9401;

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE hang
    SET SoLuongTonKho = hang.SoLuongTonKho + chiTiet.SoLuongMua
    FROM dbo.MatHang AS hang
    JOIN dbo.ChiTietHoaDon AS chiTiet WITH (UPDLOCK, HOLDLOCK)
        ON chiTiet.MaMatHang = hang.MaMatHang
    WHERE chiTiet.MaHoaDon = @MaHoaDonThuNghiem;

    DELETE FROM dbo.ChiTietHoaDon WHERE MaHoaDon = @MaHoaDonThuNghiem;
    DELETE FROM dbo.HoaDon WHERE MaHoaDon = @MaHoaDonThuNghiem;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
