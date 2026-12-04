/*=============================================================================
  TH1_2_KiemTra.sql
  Kiểm tra dữ liệu cuối của TH1 sau khi NV1 và NV2 kết thúc, trước khi reset.
  Chọn LongChau_Locking cho DR01 và DR02, hoặc LongChau_RCSI cho DR03.
  Kết quả đạt khi tồn MH0001 bằng 10 và cả hai số đếm trong khoảng mã hóa
  đơn 9100–9199 đều bằng 0.
=============================================================================*/

DECLARE @TenCSDL SYSNAME = DB_NAME();

IF @TenCSDL NOT IN (N'LongChau_Locking', N'LongChau_RCSI')
BEGIN
    SELECT @TenCSDL AS TenCSDL;
    RAISERROR(N'Chọn LongChau_Locking cho DR01 hoặc DR02, hay LongChau_RCSI cho DR03.', 16, 1);
    RETURN;
END;

DECLARE @BatGiaoTacNgamDinh BIT = CASE WHEN (@@OPTIONS & 2) = 2 THEN 1 ELSE 0 END;
SET IMPLICIT_TRANSACTIONS OFF;

BEGIN TRY
    SELECT @TenCSDL AS TenCSDL,
           'MH0001' AS MaMatHang,
           KetQua.TonKhoMH0001,
           KetQua.SoHoaDonTH1,
           KetQua.SoDongChiTietTH1,
           CASE
               WHEN KetQua.TonKhoMH0001 IS NULL THEN N'KHÔNG ĐẠT - Thiếu mặt hàng nền MH0001'
               WHEN KetQua.TonKhoMH0001 = 10
                    AND KetQua.SoHoaDonTH1 = 0
                    AND KetQua.SoDongChiTietTH1 = 0 THEN N'ĐẠT'
               ELSE N'KHÔNG ĐẠT'
           END AS KetLuan
    FROM (
        SELECT (SELECT SoLuongTonKho
                FROM dbo.MatHang
                WHERE MaMatHang = 'MH0001') AS TonKhoMH0001,
               (SELECT COUNT_BIG(*)
                FROM dbo.HoaDon
                WHERE MaHoaDon BETWEEN 9100 AND 9199) AS SoHoaDonTH1,
               (SELECT COUNT_BIG(*)
                FROM dbo.ChiTietHoaDon
                WHERE MaHoaDon BETWEEN 9100 AND 9199) AS SoDongChiTietTH1
    ) AS KetQua;
END TRY
BEGIN CATCH
    IF @BatGiaoTacNgamDinh = 1
        SET IMPLICIT_TRANSACTIONS ON;

    THROW;
END CATCH;

IF @BatGiaoTacNgamDinh = 1
    SET IMPLICIT_TRANSACTIONS ON;

GO
