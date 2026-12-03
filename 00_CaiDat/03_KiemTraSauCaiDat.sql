/*=============================================================================
  03_KiemTraSauCaiDat.sql
  Mục đích : Kiểm tra cài đặt đúng chưa TRƯỚC KHI quay video. So từng kết quả
             với giá trị "mong đợi" ghi trong chú thích. Nếu lệch -> chạy lại
             01_TaoCSDL_VaBang.sql rồi 02_ThemDuLieu.sql.
  Chạy ở   : một cửa sổ bất kỳ, bấm F5.
  Chụp ảnh : kết quả mục 1 dùng cho mục 1.3 và 3.1 của báo cáo.
=============================================================================*/
USE master
GO

-- 1. Tùy chọn của 2 CSDL
--    Mong đợi: LongChau_Locking -> RCSI_Bat = 0, ChoPhepSnapshot = ON,  ADR_Bat = 0
--              LongChau_RCSI    -> RCSI_Bat = 1, ChoPhepSnapshot = OFF, ADR_Bat = 0
SELECT name                                AS TenCSDL,
       is_read_committed_snapshot_on       AS RCSI_Bat,
       snapshot_isolation_state_desc       AS ChoPhepSnapshot,
       is_accelerated_database_recovery_on AS ADR_Bat
FROM sys.databases
WHERE name IN ('LongChau_Locking', 'LongChau_RCSI')
GO

-- 2. Số dòng mỗi bảng. Mong đợi ở cả 2 CSDL: 100 | 2436 | 4872
SELECT N'LongChau_Locking' AS TenCSDL,
       (SELECT COUNT(*) FROM LongChau_Locking.dbo.MatHang)       AS SoMatHang,
       (SELECT COUNT(*) FROM LongChau_Locking.dbo.HoaDon)        AS SoHoaDon,
       (SELECT COUNT(*) FROM LongChau_Locking.dbo.ChiTietHoaDon) AS SoDongChiTiet
UNION ALL
SELECT N'LongChau_RCSI',
       (SELECT COUNT(*) FROM LongChau_RCSI.dbo.MatHang),
       (SELECT COUNT(*) FROM LongChau_RCSI.dbo.HoaDon),
       (SELECT COUNT(*) FROM LongChau_RCSI.dbo.ChiTietHoaDon)
GO

USE LongChau_Locking
GO
-- 3. Bốn mặt hàng thực nghiệm. Mong đợi tồn kho: MH0001 = 10, MH0002 = 0, MH0003 = 10, MH0004 = 50
SELECT MaMatHang, TenMatHang, DonGia, SoLuongTonKho
FROM MatHang
WHERE MaMatHang IN ('MH0001', 'MH0002', 'MH0003', 'MH0004')
ORDER BY MaMatHang
GO

-- 4. Hóa đơn ngày 20/11/2026 (dữ liệu của TH4)
--    Mong đợi: 43 hóa đơn | 18444000 | 07:09 | 21:14
SELECT COUNT(*)      AS SoHoaDon_20_11,
       SUM(TongTien) AS DoanhThu_20_11,
       MIN(NgayLap)  AS HoaDonDauTien,
       MAX(NgayLap)  AS HoaDonCuoiCung
FROM HoaDon
WHERE NgayLap >= '2026-11-20' AND NgayLap < '2026-11-21'
GO

-- 5. Hóa đơn ngày 21/11/2026 (dùng cho PR04). Mong đợi: 39 | 23546000 | 07:05
SELECT COUNT(*)      AS SoHoaDon_21_11,
       SUM(TongTien) AS DoanhThu_21_11,
       MIN(NgayLap)  AS HoaDonDauTien
FROM HoaDon
WHERE NgayLap >= '2026-11-21' AND NgayLap < '2026-11-22'
GO

-- 6. Tổng tiền mỗi hóa đơn có khớp với chi tiết không? Mong đợi: 0
SELECT COUNT(*) AS SoHoaDonSaiTongTien
FROM HoaDon h
WHERE h.TongTien <> (SELECT SUM(ct.SoLuongMua * ct.DonGiaBan)
                     FROM ChiTietHoaDon ct
                     WHERE ct.MaHoaDon = h.MaHoaDon)
GO

-- 7. Chưa có hóa đơn thí nghiệm nào (mã từ 9000). Mong đợi: 0
SELECT COUNT(*) AS SoHoaDonThiNghiem FROM HoaDon WHERE MaHoaDon >= 9000
GO

-- 8. Các chỉ mục của bảng HoaDon. Mong đợi: PK_HoaDon (CLUSTERED) và IX_HoaDon_NgayLap (NONCLUSTERED)
SELECT name AS TenChiMuc, type_desc AS Loai
FROM sys.indexes
WHERE object_id = OBJECT_ID('HoaDon') AND name IS NOT NULL
GO

-- 9. Kích thước dữ liệu (ghi vào mục 1.3)
EXEC sp_spaceused
GO
