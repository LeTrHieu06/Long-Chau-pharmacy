-- LU01 - READ COMMITTED - Cửa sổ NV2: bán 3 lọ MH0003, hóa đơn 9302
-- Trước lượt thử chạy TH3_1_Reset.sql. Chạy cửa sổ này trong vòng 5 giây SAU KHI đã chạy cửa sổ NV1.
-- Dự kiến: cũng xem 10 (NV1 chưa ghi), ghi 7 đè lên số 8 của NV1, MaKetQua = 0.
-- Kiểm tra cuối: tồn 7 trong khi đã bán 5, đúng phải là 5 -> SAI LỆCH (lost update).

USE LongChau_Locking
GO

-- Nếu lần chạy trước bị dừng giữa chừng mà giao tác còn mở thì hủy nó đi
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLucXem INT, @TonKhoSauKhiBan INT, @MaKetQua INT

EXEC BanHang_GhiTonTheoSoDaXem
     @MaHoaDon = 9302,
     @MaMatHang = 'MH0003',
     @SoLuongBan = 3,
     @MucCoLap = 'READ COMMITTED',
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
