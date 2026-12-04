/*=============================================================================
  TH1_1_Reset.sql
  Khôi phục dữ liệu TH1 sau khi NV1 và NV2 kết thúc, trước lượt tiếp theo.
  Chọn LongChau_Locking cho DR01 và DR02, hoặc LongChau_RCSI cho DR03.
  Kết quả dự kiến là tồn MH0001 bằng 10 và không còn hóa đơn hay chi tiết
  có mã hóa đơn từ 9100 đến 9199 trong CSDL đã chọn.
=============================================================================*/

DECLARE @TenCSDL SYSNAME = DB_NAME();
SELECT @TenCSDL AS TenCSDL;

IF @TenCSDL NOT IN (N'LongChau_Locking', N'LongChau_RCSI')
BEGIN
    RAISERROR(N'Chọn LongChau_Locking cho DR01 hoặc DR02, hay LongChau_RCSI cho DR03.', 16, 1);
    RETURN;
END;

IF @@TRANCOUNT > 0
BEGIN
    RAISERROR(N'Hãy chạy reset trong cửa sổ không có giao tác đang mở.', 16, 1);
    RETURN;
END;

-- Dùng một giao tác tường minh và khôi phục tùy chọn ban đầu của phiên.
DECLARE @BatGiaoTacNgamDinh BIT = CASE WHEN (@@OPTIONS & 2) = 2 THEN 1 ELSE 0 END;
SET IMPLICIT_TRANSACTIONS OFF;

BEGIN TRY
    BEGIN TRANSACTION;

    DELETE FROM dbo.ChiTietHoaDon
    WHERE MaHoaDon BETWEEN 9100 AND 9199;

    DELETE FROM dbo.HoaDon
    WHERE MaHoaDon BETWEEN 9100 AND 9199;

    UPDATE dbo.MatHang
    SET SoLuongTonKho = 10
    WHERE MaMatHang = 'MH0001';

    IF @@ROWCOUNT = 0
        THROW 50003, N'Thiếu mặt hàng nền MH0001. Reset TH1 đã bị hủy.', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    IF @BatGiaoTacNgamDinh = 1
        SET IMPLICIT_TRANSACTIONS ON;

    THROW;
END CATCH;

IF @BatGiaoTacNgamDinh = 1
    SET IMPLICIT_TRANSACTIONS ON;

PRINT N'Đã reset TH1. Tồn kho MH0001 bằng 10 và phạm vi hóa đơn 9100–9199 đã được dọn.';
GO
