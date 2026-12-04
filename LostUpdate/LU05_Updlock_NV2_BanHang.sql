-- LU05 - READ COMMITTED + UPDLOCK - Cửa sổ NV2: bán 3 lọ MH0003, hóa đơn 9302
-- Trước lượt thử chạy TH3_1_Reset.sql. Chạy cửa sổ này trong vòng 5 giây SAU KHI đã chạy cửa sổ NV1.
-- Dự kiến: bị chặn ngay ở bước xem cho tới khi NV1 COMMIT, rồi mới xem được 8, ghi 5, MaKetQua = 0.
-- Chạy khoảng 25 đến 30 giây. Lúc NV2 đang chờ, chạy utils/TheoDoiKhoa.sql ở cửa sổ thứ ba.
-- Kiểm tra cuối: tồn 5, 2 hóa đơn -> ĐÚNG.

USE LongChau_Locking
GO

-- Nếu lần chạy trước bị dừng giữa chừng mà giao tác còn mở thì hủy nó đi
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLucXem INT, @TonKhoSauKhiBan INT, @MaKetQua INT

EXEC BanHang_KhoaMatHangTruocKhiBan
     @MaHoaDon = 9302,
     @MaMatHang = 'MH0003',
     @SoLuongBan = 3,
     @TenNhanVien = N'NV2',
     @TonKhoLucXem = @TonKhoLucXem OUTPUT,
     @TonKhoSauKhiBan = @TonKhoSauKhiBan OUTPUT,
     @MaKetQua = @MaKetQua OUTPUT

SELECT N'NV2' AS NhanVien,
       @@SPID AS MaPhien,
       @TonKhoLucXem AS TonKho_LucXem,
       @TonKhoSauKhiBan AS TonKho_SauKhiBan,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
