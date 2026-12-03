/*=============================================================================
  02_ThemDuLieu.sql
  Mục đích : Thêm dữ liệu nền (baseline) vào LongChau_Locking, rồi chép y hệt
             sang LongChau_RCSI. Chạy lại được nhiều lần (xóa dữ liệu cũ trước).
  Chạy ở   : một cửa sổ bất kỳ, bấm F5 một lần (mất vài giây).

  Dữ liệu  :
   1) 100 mặt hàng MH0001..MH0100. Danh mục được soạn với sự hỗ trợ của AI;
      tên và giá chỉ mang tính minh họa, KHÔNG phải dữ liệu thật của FPT Long
      Châu (ghi rõ điều này ở mục 1.3 của báo cáo).
      4 mặt hàng đầu dành riêng cho thực nghiệm, mỗi tình huống dùng 1 mặt hàng
      riêng để các tình huống không ảnh hưởng nhau:
         MH0001  Paracetamol 500mg     tồn 10   -> TH1 Hủy hóa đơn (dirty read)
         MH0002  Khẩu trang y tế       tồn 0    -> TH2 Nhập bổ sung (non-repeatable read)
         MH0003  Vitamin C 500mg       tồn 10   -> TH3 Hai NV cùng bán (lost update)
         MH0004  Nước muối sinh lý     tồn 50   -> TH4 Tổng hợp cuối ca (phantom)

   2) Hóa đơn lịch sử 01/10/2026 -> 30/11/2026 (61 ngày), sinh bằng vòng lặp
      WHILE theo công thức cố định, nên máy nào chạy cũng ra CÙNG dữ liệu:
         - Ngày thứ d (d = 0..60) có 36 + (5*d) % 9 hóa đơn (từ 36 đến 44).
         - Hóa đơn thứ k (k = 0, 1, ...) của ngày d lập lúc
              07:00 + (k*870)/SoHoaDonTrongNgay phút + (d*7 + k*13) % 11 phút
           (rải đều từ khoảng 07:00 đến 21:20).
         - Mã hóa đơn tăng dần 1, 2, 3, ... Mỗi hóa đơn có 1 + MaHoaDon % 3 dòng.
         - Dòng thứ j (j = 1, 2, 3) bán mặt hàng số 5 + (MaHoaDon*17 + j*37) % 96,
           tức chỉ MH0005..MH0100, KHÔNG đụng 4 mặt hàng thực nghiệm;
           số lượng = 1 + (MaHoaDon + j) % 3; đơn giá bán = đơn giá hiện tại.
      Kết quả (tính trước bằng công thức):
         2.436 hóa đơn, 4.872 dòng chi tiết.
         Ngày 20/11/2026: 43 hóa đơn, doanh thu 18.444.000 đ, hóa đơn cuối lúc 21:14.
         Ngày 21/11/2026: 39 hóa đơn, doanh thu 23.546.000 đ, hóa đơn đầu lúc 07:05.

  Mã hóa đơn từ 9000 trở lên dành cho các thí nghiệm (Reset sẽ xóa chúng).
=============================================================================*/
USE LongChau_Locking
GO
SET NOCOUNT ON
GO

-- Xóa dữ liệu cũ: xóa bảng con trước, bảng cha sau (vì có khóa ngoại)
DELETE FROM ChiTietHoaDon
DELETE FROM HoaDon
DELETE FROM MatHang
GO

-------------------------------------------------------------------------------
-- 1. Danh mục 100 mặt hàng
-------------------------------------------------------------------------------
INSERT INTO MatHang (MaMatHang, TenMatHang, DonGia, SoLuongTonKho) VALUES
('MH0001', N'Paracetamol 500mg (hộp 10 vỉ x 10 viên nén)', 35000, 10),
('MH0002', N'Khẩu trang y tế 4 lớp (hộp 50 cái)', 45000, 0),
('MH0003', N'Vitamin C 500mg (lọ 100 viên nén)', 60000, 10),
('MH0004', N'Nước muối sinh lý NaCl 0,9% (chai 500ml)', 12000, 50),
('MH0005', N'Paracetamol 650mg (hộp 10 vỉ x 10 viên)', 48000, 64),
('MH0006', N'Paracetamol 250mg gói bột (hộp 12 gói)', 30000, 101),
('MH0007', N'Ibuprofen 400mg (hộp 10 vỉ x 10 viên)', 85000, 138),
('MH0008', N'Ibuprofen 200mg (hộp 2 vỉ x 10 viên)', 26000, 175),
('MH0009', N'Aspirin 81mg (hộp 10 vỉ x 10 viên)', 42000, 51),
('MH0010', N'Diclofenac 50mg (hộp 10 vỉ x 10 viên)', 38000, 88),
('MH0011', N'Meloxicam 7,5mg (hộp 3 vỉ x 10 viên)', 33000, 125),
('MH0012', N'Miếng dán hạ sốt (hộp 6 miếng)', 55000, 162),
('MH0013', N'Dầu gió xanh (chai 12ml)', 42000, 199),
('MH0014', N'Cao dán giảm đau (hộp 20 miếng)', 68000, 75),
('MH0015', N'Loratadin 10mg (hộp 10 vỉ x 10 viên)', 45000, 112),
('MH0016', N'Cetirizin 10mg (hộp 10 vỉ x 10 viên)', 40000, 149),
('MH0017', N'Fexofenadin 60mg (hộp 1 vỉ x 10 viên)', 28000, 186),
('MH0018', N'Clorpheniramin 4mg (lọ 200 viên)', 22000, 62),
('MH0019', N'Acetylcystein 200mg (hộp 30 gói)', 65000, 99),
('MH0020', N'Bromhexin 8mg (hộp 3 vỉ x 10 viên)', 24000, 136),
('MH0021', N'Siro ho thảo dược (chai 100ml)', 52000, 173),
('MH0022', N'Viên ngậm thảo dược (hộp 24 viên)', 35000, 49),
('MH0023', N'Xịt mũi nước biển sâu (chai 75ml)', 89000, 86),
('MH0024', N'Dung dịch nhỏ mũi NaCl 0,9% (lọ 10ml)', 5000, 123),
('MH0025', N'Xịt họng keo ong (chai 30ml)', 120000, 160),
('MH0026', N'Dextromethorphan 15mg (hộp 10 vỉ x 10 viên)', 58000, 197),
('MH0027', N'Omeprazol 20mg (hộp 3 vỉ x 10 viên)', 54000, 73),
('MH0028', N'Esomeprazol 40mg (hộp 2 vỉ x 7 viên)', 98000, 110),
('MH0029', N'Men vi sinh Bacillus clausii (hộp 20 ống)', 135000, 147),
('MH0030', N'Oresol bù nước điện giải (hộp 20 gói)', 40000, 184),
('MH0031', N'Loperamid 2mg (hộp 10 vỉ x 10 viên)', 36000, 60),
('MH0032', N'Domperidon 10mg (hộp 10 vỉ x 10 viên)', 47000, 97),
('MH0033', N'Simethicon 80mg (hộp 10 vỉ x 10 viên)', 72000, 134),
('MH0034', N'Than hoạt tính (lọ 100 viên)', 39000, 171),
('MH0035', N'Trà gừng hòa tan (hộp 10 gói)', 32000, 47),
('MH0036', N'Gel dạ dày nhôm magnesi (hộp 20 gói)', 78000, 84),
('MH0037', N'Lactulose dung dịch uống (hộp 20 gói)', 110000, 121),
('MH0038', N'Berberin 100mg (lọ 100 viên)', 15000, 158),
('MH0039', N'Vitamin C 1000mg sủi (tuýp 20 viên)', 75000, 195),
('MH0040', N'Vitamin D3 1000IU (lọ 100 viên nang)', 180000, 71),
('MH0041', N'Vitamin E 400IU (hộp 3 vỉ x 10 viên)', 95000, 108),
('MH0042', N'Vitamin B1-B6-B12 (hộp 10 vỉ x 10 viên)', 68000, 145),
('MH0043', N'Vitamin tổng hợp cho người lớn (lọ 60 viên)', 320000, 182),
('MH0044', N'Vitamin tổng hợp cho trẻ em (lọ 60 viên nhai)', 265000, 58),
('MH0045', N'Canxi + Vitamin D3 (lọ 60 viên)', 210000, 95),
('MH0046', N'Sắt + Acid folic (hộp 3 vỉ x 10 viên)', 88000, 132),
('MH0047', N'Kẽm gluconat 70mg (hộp 10 vỉ x 10 viên)', 92000, 169),
('MH0048', N'Magnesi B6 (hộp 5 vỉ x 10 viên)', 64000, 45),
('MH0049', N'Omega-3 dầu cá 1000mg (lọ 100 viên)', 285000, 82),
('MH0050', N'Glucosamin 1500mg (lọ 60 viên)', 390000, 119),
('MH0051', N'Collagen thủy phân (hộp 30 gói)', 520000, 156),
('MH0052', N'Viên uống bổ mắt Lutein (hộp 30 viên)', 240000, 193),
('MH0053', N'Men bia tươi (lọ 100 viên)', 145000, 69),
('MH0054', N'Sữa ong chúa (lọ 60 viên)', 310000, 106),
('MH0055', N'Tinh chất nghệ Nano Curcumin (lọ 30 viên)', 275000, 143),
('MH0056', N'Trà thảo mộc an thần (hộp 20 túi lọc)', 58000, 180),
('MH0057', N'Viên uống hỗ trợ giấc ngủ Melatonin 3mg (lọ 60 viên)', 230000, 56),
('MH0058', N'Siro bổ sung kẽm cho trẻ (chai 100ml)', 125000, 93),
('MH0059', N'Amlodipin 5mg (hộp 3 vỉ x 10 viên)', 30000, 130),
('MH0060', N'Losartan 50mg (hộp 3 vỉ x 10 viên)', 62000, 167),
('MH0061', N'Atorvastatin 10mg (hộp 3 vỉ x 10 viên)', 75000, 43),
('MH0062', N'Metformin 500mg (hộp 10 vỉ x 10 viên)', 85000, 80),
('MH0063', N'Bisoprolol 5mg (hộp 3 vỉ x 10 viên)', 57000, 117),
('MH0064', N'Clopidogrel 75mg (hộp 2 vỉ x 14 viên)', 168000, 154),
('MH0065', N'Amoxicilin 500mg (hộp 10 vỉ x 10 viên nang)', 90000, 191),
('MH0066', N'Cefuroxim 500mg (hộp 2 vỉ x 5 viên)', 115000, 67),
('MH0067', N'Azithromycin 500mg (hộp 1 vỉ x 3 viên)', 66000, 104),
('MH0068', N'Kem bôi da Hydrocortison 1% (tuýp 10g)', 28000, 141),
('MH0069', N'Kem trị nấm Clotrimazol 1% (tuýp 20g)', 25000, 178),
('MH0070', N'Gel trị mụn Benzoyl peroxid 5% (tuýp 15g)', 98000, 54),
('MH0071', N'Dung dịch sát khuẩn Povidon iod 10% (chai 90ml)', 34000, 91),
('MH0072', N'Oxy già 3% (chai 60ml)', 6000, 128),
('MH0073', N'Cồn y tế 70 độ (chai 500ml)', 30000, 165),
('MH0074', N'Nước mắt nhân tạo (lọ 10ml)', 62000, 41),
('MH0075', N'Thuốc nhỏ mắt Natri clorid 0,9% (lọ 10ml)', 4000, 78),
('MH0076', N'Kem chống nắng SPF50 (tuýp 50ml)', 385000, 115),
('MH0077', N'Sữa rửa mặt dịu nhẹ (chai 150ml)', 215000, 152),
('MH0078', N'Kem dưỡng ẩm da nhạy cảm (tuýp 50ml)', 340000, 189),
('MH0079', N'Nước tẩy trang micellar (chai 400ml)', 295000, 65),
('MH0080', N'Son dưỡng môi không màu (thỏi 4g)', 79000, 102),
('MH0081', N'Nhiệt kế điện tử đầu mềm (cái)', 95000, 139),
('MH0082', N'Nhiệt kế hồng ngoại đo trán (cái)', 650000, 176),
('MH0083', N'Máy đo huyết áp bắp tay điện tử (cái)', 890000, 52),
('MH0084', N'Máy đo đường huyết kèm 25 que thử (bộ)', 620000, 89),
('MH0085', N'Que thử đường huyết (hộp 50 que)', 410000, 126),
('MH0086', N'Máy xông khí dung (cái)', 990000, 163),
('MH0087', N'Bông y tế (gói 100g)', 18000, 200),
('MH0088', N'Băng gạc vô trùng (hộp 10 miếng)', 22000, 76),
('MH0089', N'Băng cá nhân (hộp 100 miếng)', 36000, 113),
('MH0090', N'Băng thun y tế (cuộn)', 27000, 150),
('MH0091', N'Găng tay y tế không bột (hộp 100 cái)', 115000, 187),
('MH0092', N'Khẩu trang KN95 (hộp 10 cái)', 60000, 63),
('MH0093', N'Que thử thai (hộp 1 que)', 25000, 100),
('MH0094', N'Bơm kim tiêm 5ml (hộp 100 cái)', 135000, 137),
('MH0095', N'Nước súc miệng sát khuẩn (chai 250ml)', 72000, 174),
('MH0096', N'Kem đánh răng dược liệu (tuýp 100g)', 38000, 50),
('MH0097', N'Dung dịch vệ sinh phụ nữ (chai 150ml)', 86000, 87),
('MH0098', N'Gel rửa tay khô (chai 500ml)', 99000, 124),
('MH0099', N'Tăm bông trẻ em (hộp 200 que)', 29000, 161),
('MH0100', N'Sữa tắm gội thảo dược cho bé (chai 250ml)', 148000, 198)
GO

-------------------------------------------------------------------------------
-- 2. Sinh hóa đơn lịch sử bằng vòng lặp WHILE (toàn bộ nằm trong 1 giao tác)
-------------------------------------------------------------------------------
DECLARE @NgayThu INT = 0               -- d: ngày thứ mấy kể từ 01/10/2026 (0..60)
DECLARE @SoHoaDonTrongNgay INT         -- số hóa đơn của ngày d
DECLARE @ThuTuHoaDonTrongNgay INT      -- k: hóa đơn thứ mấy trong ngày (bắt đầu từ 0)
DECLARE @SoPhutTuDauNgay INT           -- số phút tính từ 00:00 của ngày đó
DECLARE @NgayLap DATETIME2(0)
DECLARE @MaHoaDon INT = 0              -- mã hóa đơn tăng dần
DECLARE @SoDongChiTiet INT             -- số dòng chi tiết của hóa đơn
DECLARE @ThuTuDongChiTiet INT          -- j: dòng chi tiết thứ mấy (bắt đầu từ 1)
DECLARE @SoThuTuMatHang INT            -- số thứ tự mặt hàng được bán: 5..100
DECLARE @MaMatHang CHAR(6)
DECLARE @SoLuongMua INT
DECLARE @DonGia DECIMAL(12, 0)
DECLARE @TongTien DECIMAL(14, 0)

BEGIN TRANSACTION
BEGIN TRY
    WHILE @NgayThu < 61
    BEGIN
        SET @SoHoaDonTrongNgay = 36 + ((5 * @NgayThu) % 9)
        SET @ThuTuHoaDonTrongNgay = 0
        WHILE @ThuTuHoaDonTrongNgay < @SoHoaDonTrongNgay
        BEGIN
            SET @MaHoaDon = @MaHoaDon + 1
            SET @SoPhutTuDauNgay = 420 + ((@ThuTuHoaDonTrongNgay * 870) / @SoHoaDonTrongNgay)
                                 + ((@NgayThu * 7 + @ThuTuHoaDonTrongNgay * 13) % 11)
            SET @NgayLap = DATEADD(MINUTE, @SoPhutTuDauNgay, DATEADD(DAY, @NgayThu, CAST('2026-10-01' AS DATETIME2(0))))

            -- Thêm hóa đơn trước với TongTien = 0, có chi tiết rồi mới cập nhật tổng tiền
            INSERT INTO HoaDon (MaHoaDon, NgayLap, TongTien) VALUES (@MaHoaDon, @NgayLap, 0)

            SET @SoDongChiTiet = 1 + (@MaHoaDon % 3)
            SET @TongTien = 0
            SET @ThuTuDongChiTiet = 1
            WHILE @ThuTuDongChiTiet <= @SoDongChiTiet
            BEGIN
                SET @SoThuTuMatHang = 5 + ((@MaHoaDon * 17 + @ThuTuDongChiTiet * 37) % 96)
                SET @MaMatHang = 'MH' + RIGHT('0000' + CAST(@SoThuTuMatHang AS VARCHAR(3)), 4)
                SET @SoLuongMua = 1 + ((@MaHoaDon + @ThuTuDongChiTiet) % 3)
                SELECT @DonGia = DonGia FROM MatHang WHERE MaMatHang = @MaMatHang

                INSERT INTO ChiTietHoaDon (MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan)
                VALUES (@MaHoaDon, @MaMatHang, @SoLuongMua, @DonGia)

                SET @TongTien = @TongTien + @SoLuongMua * @DonGia
                SET @ThuTuDongChiTiet = @ThuTuDongChiTiet + 1
            END

            UPDATE HoaDon SET TongTien = @TongTien WHERE MaHoaDon = @MaHoaDon
            SET @ThuTuHoaDonTrongNgay = @ThuTuHoaDonTrongNgay + 1
        END
        SET @NgayThu = @NgayThu + 1
    END
END TRY
BEGIN CATCH
    PRINT N'LỖI khi sinh hóa đơn: ' + ERROR_MESSAGE()
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
    RETURN
END CATCH
COMMIT TRANSACTION
PRINT N'LongChau_Locking: đã sinh ' + CAST(@MaHoaDon AS NVARCHAR(10)) + N' hóa đơn.'
GO

-------------------------------------------------------------------------------
-- 3. Chép y hệt dữ liệu sang LongChau_RCSI (tên 3 phần: CSDL.dbo.Bang)
-------------------------------------------------------------------------------
USE LongChau_RCSI
GO
SET NOCOUNT ON
DELETE FROM ChiTietHoaDon
DELETE FROM HoaDon
DELETE FROM MatHang

INSERT INTO MatHang (MaMatHang, TenMatHang, DonGia, SoLuongTonKho)
SELECT MaMatHang, TenMatHang, DonGia, SoLuongTonKho FROM LongChau_Locking.dbo.MatHang

INSERT INTO HoaDon (MaHoaDon, NgayLap, TongTien)
SELECT MaHoaDon, NgayLap, TongTien FROM LongChau_Locking.dbo.HoaDon

INSERT INTO ChiTietHoaDon (MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan)
SELECT MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan FROM LongChau_Locking.dbo.ChiTietHoaDon

PRINT N'LongChau_RCSI: đã chép dữ liệu từ LongChau_Locking.'
GO

-------------------------------------------------------------------------------
-- 4. Đếm nhanh (mong đợi: 100 | 2436 | 4872 ở cả 2 CSDL).
--    Kiểm tra kỹ hơn: chạy 03_KiemTraSauCaiDat.sql
-------------------------------------------------------------------------------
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
