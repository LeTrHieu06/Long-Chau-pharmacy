USE LongChau_Locking;
GO

-- REPEATABLE READ
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- Ngày tổng hợp là 20/11/2026: dữ liệu nền có sẵn 43 hóa đơn, doanh thu 18.444.000 đ
DECLARE @Ngay DATE = '2026-11-20';

BEGIN TRY
    BEGIN TRANSACTION;

    PRINT CONCAT(N'[NV1 ', CONVERT(VARCHAR(12), SYSDATETIME(), 114), N'] Tổng hợp lần 1');
    EXEC dbo.TinhDoanhThuTrongNgay @NgayTongHop = @Ngay;
    -- Trong lúc chờ, NV2 lập thêm một hóa đơn mới của ngày này
    WAITFOR DELAY '00:00:15';

    -- Tổng hợp lần 2 bằng đúng thủ tục của lần 1 để so hai kết quả
    PRINT CONCAT(N'[NV1 ', CONVERT(VARCHAR(12), SYSDATETIME(), 114), N'] Tổng hợp lần 2');
    EXEC dbo.TinhDoanhThuTrongNgay @NgayTongHop = @Ngay;

    -- Danh sách hóa đơn trong ngày; hóa đơn mới của NV2 (nếu NV1 thấy được) nằm ở cuối
    SELECT MaHoaDon, NgayLap, TongTien
    FROM dbo.HoaDon
    WHERE CONVERT(DATE, NgayLap) = @Ngay
    ORDER BY NgayLap, MaHoaDon;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- Trả mức cô lập của cửa sổ này về mặc định, để lệnh chạy sau trong cùng cửa sổ không bị ảnh hưởng
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
GO
