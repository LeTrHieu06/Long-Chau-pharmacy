-- TH2: đưa tồn kho MH0002 về 0. Chạy trước mỗi lượt.
USE LongChau_Locking
GO

UPDATE MatHang
SET SoLuongTonKho = 0
WHERE MaMatHang = 'MH0002'

SELECT MaMatHang, TenMatHang, SoLuongTonKho
FROM MatHang
WHERE MaMatHang = 'MH0002'
GO
