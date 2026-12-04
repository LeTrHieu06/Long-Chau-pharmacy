-- TH3: đưa dữ liệu về trạng thái ban đầu. Chạy TRƯỚC MỖI lượt thử.
-- MH0003 về tồn 10, xóa các hóa đơn thí nghiệm của TH3 (mã 9300..9399).
-- Nếu file này chạy mãi không xong: còn cửa sổ NV1/NV2 chưa kết thúc giao tác.
-- Chờ cửa sổ đó chạy xong, hoặc sang cửa sổ đó chạy: IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION

USE LongChau_Locking
GO

-- Xóa chi tiết trước, hóa đơn sau (vì ChiTietHoaDon có khóa ngoại tới HoaDon)
DELETE FROM ChiTietHoaDon WHERE MaHoaDon BETWEEN 9300 AND 9399
DELETE FROM HoaDon WHERE MaHoaDon BETWEEN 9300 AND 9399

UPDATE MatHang
SET SoLuongTonKho = 10
WHERE MaMatHang = 'MH0003'
GO

-- Mong đợi: tồn kho = 10, số hóa đơn thí nghiệm = 0
SELECT MaMatHang, TenMatHang, SoLuongTonKho,
       (SELECT COUNT(*) FROM HoaDon WHERE MaHoaDon BETWEEN 9300 AND 9399) AS SoHoaDonThiNghiem
FROM MatHang
WHERE MaMatHang = 'MH0003'
GO
