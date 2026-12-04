-- LU02 - REPEATABLE READ - Cửa sổ NV2: bán 3 lọ MH0003, hóa đơn 9302
-- Trước lượt thử chạy TH3_1_Reset.sql. Chạy cửa sổ này trong vòng 5 giây SAU KHI đã chạy cửa sổ NV1.
-- Dự kiến: xem 10 và giữ khóa S; tới bước ghi thì hai bên chờ nhau (deadlock).
-- NV2 bị chọn làm nạn nhân: MaKetQua = 1205, TonKho_SauKhiBan = NULL, không có hóa đơn 9302.
-- Kiểm tra cuối: tồn 8, 1 hóa đơn -> ĐÚNG. Sau đó chạy TH3_3_XemDeadlock.sql để lấy đồ thị.

USE LongChau_Locking
GO

-- Nếu lần chạy trước bị dừng giữa chừng mà giao tác còn mở thì hủy nó đi
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION

-- Cho SQL Server ưu tiên hủy NV2 khi có deadlock, để kết quả mỗi lượt giống nhau
SET DEADLOCK_PRIORITY LOW

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLucXem INT, @TonKhoSauKhiBan INT, @MaKetQua INT

EXEC BanHang_GhiTonTheoSoDaXem
     @MaHoaDon = 9302,
     @MaMatHang = 'MH0003',
     @SoLuongBan = 3,
     @MucCoLap = 'REPEATABLE READ',
     @TenNhanVien = N'NV2',
     @TonKhoLucXem = @TonKhoLucXem OUTPUT,
     @TonKhoSauKhiBan = @TonKhoSauKhiBan OUTPUT,
     @MaKetQua = @MaKetQua OUTPUT

SET DEADLOCK_PRIORITY NORMAL

SELECT N'NV2' AS NhanVien,
       @@SPID AS MaPhien,
       @TonKhoLucXem AS TonKho_LucXem,
       @TonKhoSauKhiBan AS TonKho_SauKhiBan,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
