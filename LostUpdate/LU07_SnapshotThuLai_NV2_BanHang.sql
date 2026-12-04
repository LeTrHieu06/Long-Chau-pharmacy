-- LU07 - SNAPSHOT + thử lại - Cửa sổ NV2: bán 3 lọ MH0003, hóa đơn 9302
-- Trước lượt thử chạy TH3_1_Reset.sql. Chạy cửa sổ này trong vòng 5 giây SAU KHI đã chạy cửa sổ NV1.
-- Dự kiến: lần 1 xem 10, tới bước ghi bị lỗi 3960; lần 2 xem 8, ghi 5, MaKetQua = 0, SoLanDaThu = 2.
-- Chạy khoảng 30 giây (mỗi lần thử có 15 giây tư vấn khách).
-- Kiểm tra cuối: tồn 5, 2 hóa đơn -> ĐÚNG.

USE LongChau_Locking
GO

-- Nếu lần chạy trước bị dừng giữa chừng mà giao tác còn mở thì hủy nó đi
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION

DECLARE @LucBatDau DATETIME2 = SYSDATETIME()
DECLARE @TonKhoLucXem INT, @TonKhoSauKhiBan INT, @MaKetQua INT
DECLARE @LanThu INT = 0

-- Vòng thử lại nằm ở script gọi (thủ tục không gọi thủ tục khác). Thử tối đa 3 lần.
WHILE @LanThu < 3
BEGIN
    SET @LanThu = @LanThu + 1
    PRINT N'--- NV2 bán hàng, lần thử ' + CAST(@LanThu AS VARCHAR(10)) + N' ---'

    EXEC BanHang_GhiTonTheoSoDaXem
         @MaHoaDon = 9302,
         @MaMatHang = 'MH0003',
         @SoLuongBan = 3,
         @MucCoLap = 'SNAPSHOT',
         @TenNhanVien = N'NV2',
         @TonKhoLucXem = @TonKhoLucXem OUTPUT,
         @TonKhoSauKhiBan = @TonKhoSauKhiBan OUTPUT,
         @MaKetQua = @MaKetQua OUTPUT

    -- Chỉ thử lại khi giao tác bị hủy do tranh chấp: 1205 (deadlock) hoặc 3960 (xung đột SNAPSHOT).
    -- Lần thử bị hủy đã ROLLBACK hết nên dùng lại được mã hóa đơn 9302.
    IF @MaKetQua <> 1205 AND @MaKetQua <> 3960
        BREAK
END

SELECT N'NV2' AS NhanVien,
       @@SPID AS MaPhien,
       @LanThu AS SoLanDaThu,
       @TonKhoLucXem AS TonKho_LucXem,
       @TonKhoSauKhiBan AS TonKho_SauKhiBan,
       @MaKetQua AS MaKetQua,
       CAST(DATEDIFF(MILLISECOND, @LucBatDau, SYSDATETIME()) / 1000.0 AS DECIMAL(5,1)) AS ThoiGianChay_giay
GO
