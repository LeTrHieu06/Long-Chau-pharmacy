USE LongChau_Locking;
GO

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

-- Mong đợi sau reset: tồn MH0004 = 50, ngày 20/11/2026 còn 43 hóa đơn, không còn hóa đơn thí nghiệm
SELECT (SELECT SoLuongTonKho FROM dbo.MatHang WHERE MaMatHang = 'MH0004') AS TonKho_MH0004,
       (SELECT COUNT(*) FROM dbo.HoaDon WHERE CONVERT(DATE, NgayLap) = '2026-11-20') AS SoHoaDon_20_11,
       (SELECT COUNT(*) FROM dbo.HoaDon WHERE MaHoaDon BETWEEN 9400 AND 9499) AS SoHoaDonThiNghiem;
GO
