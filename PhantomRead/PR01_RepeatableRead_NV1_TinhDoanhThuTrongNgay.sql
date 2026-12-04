USE LongChau_Locking;
GO

-- REPEATABLE READ
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
-- Ngày tổng hợp là 20/11/2026: dữ liệu nền có sẵn 43 hóa đơn, doanh thu 18.444.000 đ
-- Dự kiến: bước 1 đếm được 43 hóa đơn; danh sách chi tiết có 44 dòng, thêm hóa đơn 9401 ở cuối -> có phantom. NV2 không phải chờ.
DECLARE @Ngay DATE = '2026-11-20';

BEGIN TRY
    BEGIN TRANSACTION;

    -- Bước 1: đếm số hóa đơn và tính doanh thu trong ngày
    PRINT CONCAT(N'[NV1 ', CONVERT(VARCHAR(12), SYSDATETIME(), 114), N'] Đếm hóa đơn và tính doanh thu');
    EXEC dbo.TinhDoanhThuTrongNgay @NgayTongHop = @Ngay;
    -- Trong lúc chờ, NV2 lập thêm một hóa đơn mới của ngày này
    WAITFOR DELAY '00:00:15';

    -- Bước 2: in chi tiết hóa đơn trong ngày, cùng điều kiện ngày với bước 1.
    -- Nếu có phantom thì số dòng ở đây nhiều hơn số hóa đơn đã đếm ở bước 1
    PRINT CONCAT(N'[NV1 ', CONVERT(VARCHAR(12), SYSDATETIME(), 114), N'] In chi tiết hóa đơn');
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
