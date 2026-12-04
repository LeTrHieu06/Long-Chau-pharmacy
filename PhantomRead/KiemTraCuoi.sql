USE LongChau_Locking;
GO

-- Chạy sau khi NV1 và NV2 kết thúc, trước khi reset.
DECLARE @MaHoaDonThuNghiem INT = 9401;
DECLARE @NgayTongHop DATE = '2026-11-20';

SELECT @NgayTongHop = CONVERT(DATE, NgayLap)
FROM dbo.HoaDon
WHERE MaHoaDon = @MaHoaDonThuNghiem;

EXEC dbo.TinhDoanhThuTrongNgay @NgayTongHop = @NgayTongHop;

SELECT MaHoaDon, NgayLap, TongTien
FROM dbo.HoaDon
WHERE MaHoaDon = @MaHoaDonThuNghiem;
GO

