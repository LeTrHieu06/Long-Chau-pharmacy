-- TH3: kiểm tra cuối. Chạy SAU KHI cả NV1 và NV2 đã chạy xong.
-- So tồn kho thực tế của MH0003 với số đúng phải có:
--     tồn kho đúng = 10 (ban đầu) - tổng số lượng trên các hóa đơn ĐÃ LƯU ĐƯỢC
-- Hóa đơn của giao tác bị hủy (lỗi 1205, 3960) không được lưu nên không tính.

USE LongChau_Locking
GO

DECLARE @TonKhoThucTe INT, @SoHoaDonDaLuu INT, @TongSoLuongDaBan INT, @TonKhoDungPhaiLa INT

SELECT @TonKhoThucTe = SoLuongTonKho
FROM MatHang
WHERE MaMatHang = 'MH0003'

SELECT @SoHoaDonDaLuu = COUNT(*), @TongSoLuongDaBan = ISNULL(SUM(SoLuongMua), 0)
FROM ChiTietHoaDon
WHERE MaMatHang = 'MH0003' AND MaHoaDon BETWEEN 9300 AND 9399

SET @TonKhoDungPhaiLa = 10 - @TongSoLuongDaBan

SELECT @TonKhoThucTe      AS TonKho_ThucTe,
       @SoHoaDonDaLuu     AS SoHoaDon_DaLuu,
       @TongSoLuongDaBan  AS TongSoLuong_DaBan,
       @TonKhoDungPhaiLa  AS TonKho_DungPhaiLa,
       CASE WHEN @TonKhoThucTe = @TonKhoDungPhaiLa THEN N'ĐÚNG'
            ELSE N'SAI LỆCH (lost update)'
       END AS KetLuan

-- Các hóa đơn thí nghiệm đã lưu được
SELECT HoaDon.MaHoaDon, HoaDon.NgayLap, ChiTietHoaDon.SoLuongMua, ChiTietHoaDon.DonGiaBan, HoaDon.TongTien
FROM HoaDon
JOIN ChiTietHoaDon ON ChiTietHoaDon.MaHoaDon = HoaDon.MaHoaDon
WHERE HoaDon.MaHoaDon BETWEEN 9300 AND 9399
ORDER BY HoaDon.MaHoaDon
GO
