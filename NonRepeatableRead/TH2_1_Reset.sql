/*
  TH2_1_Reset.sql - TH2 Nhập bổ sung hàng (non-repeatable read)
  Mục đích : Đưa tồn kho MH0002 về 0 (hết hàng)
*/
USE LongChau_Locking
GO

UPDATE MatHang
SET SoLuongTonKho = 0
WHERE MaMatHang = 'MH0002'

SELECT MaMatHang, TenMatHang, SoLuongTonKho
FROM MatHang
WHERE MaMatHang = 'MH0002'
GO
