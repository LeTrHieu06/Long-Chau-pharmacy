-- TH3: Hai nhân viên cùng bán một mặt hàng (lost update)
-- File này tạo 3 thủ tục bán hàng. Chạy 1 lần trước khi thí nghiệm, chạy lại được.
-- Cả 3 thủ tục làm cùng một việc: xem tồn kho, tư vấn khách 15 giây, trừ tồn kho, lập hóa đơn.
-- Chỗ khác nhau là CÁCH XEM và CÁCH GHI tồn kho.
--
-- @MaKetQua: 0 = đã COMMIT | 1 = không đủ hàng hoặc sai mã, đã ROLLBACK | -1 = sai mức cô lập
--            1205 = bị hủy vì deadlock | 3960 = bị hủy vì xung đột cập nhật ở SNAPSHOT

USE LongChau_Locking
GO

-- Thủ tục 1: xem tồn kho, rồi ghi tồn kho mới TÍNH TỪ SỐ ĐÃ XEM (cách viết dễ bị lost update)
-- NV1 và NV2 dùng chung thủ tục này, mức cô lập truyền qua @MucCoLap
CREATE OR ALTER PROCEDURE BanHang_GhiTonTheoSoDaXem
    @MaHoaDon        INT,
    @MaMatHang       CHAR(6),
    @SoLuongBan      INT,
    @MucCoLap        VARCHAR(20),
    @TenNhanVien     NVARCHAR(20),
    @TonKhoLucXem    INT OUTPUT,     -- tồn kho đọc được lúc đầu
    @TonKhoSauKhiBan INT OUTPUT,     -- tồn kho đã ghi xuống bảng (NULL nếu không ghi được)
    @MaKetQua        INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    DECLARE @DonGia DECIMAL(12, 0)

    SET @MaKetQua = 0
    SET @TonKhoLucXem = NULL
    SET @TonKhoSauKhiBan = NULL

    -- Đặt mức cô lập trước khi mở giao tác
    IF @MucCoLap = 'READ COMMITTED'       SET TRANSACTION ISOLATION LEVEL READ COMMITTED
    ELSE IF @MucCoLap = 'REPEATABLE READ' SET TRANSACTION ISOLATION LEVEL REPEATABLE READ
    ELSE IF @MucCoLap = 'SERIALIZABLE'    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE
    ELSE IF @MucCoLap = 'SNAPSHOT'        SET TRANSACTION ISOLATION LEVEL SNAPSHOT
    ELSE
    BEGIN
        PRINT N'Mức cô lập không hợp lệ'
        SET @MaKetQua = -1
        RETURN
    END

    BEGIN TRANSACTION
    BEGIN TRY
        -- Bước 1: xem tồn kho và đơn giá
        SELECT @TonKhoLucXem = SoLuongTonKho, @DonGia = DonGia
        FROM MatHang
        WHERE MaMatHang = @MaMatHang

        IF @TonKhoLucXem IS NULL
        BEGIN
            PRINT N'Không tìm thấy mặt hàng ' + @MaMatHang
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Xem tồn kho = '
              + CAST(@TonKhoLucXem AS VARCHAR(10)) + N', đang tư vấn khách'

        -- Bước 2: tư vấn khách (trong lúc này nhân viên kia cũng xem tồn kho)
        WAITFOR DELAY '00:00:15'

        -- Bước 3: kiểm tra đủ hàng theo số đã xem
        IF @TonKhoLucXem < @SoLuongBan
        BEGIN
            PRINT N'[' + @TenNhanVien + N'] Không đủ hàng để bán'
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        -- Bước 4: tồn kho mới = số ĐÃ XEM ở bước 1 - số bán (đây là chỗ gây lost update)
        SET @TonKhoSauKhiBan = @TonKhoLucXem - @SoLuongBan

        UPDATE MatHang
        SET SoLuongTonKho = @TonKhoSauKhiBan
        WHERE MaMatHang = @MaMatHang

        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Ghi tồn kho = '
              + CAST(@TonKhoLucXem AS VARCHAR(10)) + N' - ' + CAST(@SoLuongBan AS VARCHAR(10))
              + N' = ' + CAST(@TonKhoSauKhiBan AS VARCHAR(10))

        -- Bước 5: lập hóa đơn (NgayLap lấy mặc định là lúc bán)
        INSERT INTO HoaDon (MaHoaDon, TongTien)
        VALUES (@MaHoaDon, @SoLuongBan * @DonGia)

        INSERT INTO ChiTietHoaDon (MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan)
        VALUES (@MaHoaDon, @MaMatHang, @SoLuongBan, @DonGia)
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()
        SET @TonKhoSauKhiBan = NULL     -- giao tác bị hủy nên số đã ghi (nếu có) cũng mất
        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] LỖI '
              + CAST(ERROR_NUMBER() AS VARCHAR(10)) + N': ' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
        RETURN
    END CATCH

    COMMIT TRANSACTION
    PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] COMMIT hóa đơn '
          + CAST(@MaHoaDon AS VARCHAR(10))
END
GO

-- Thủ tục 2 (cách sửa 1): giống thủ tục 1, chỉ thêm WITH (UPDLOCK) ở câu xem tồn kho
-- Khóa U giữ tới hết giao tác, nên nhân viên thứ hai phải chờ ngay ở bước xem
CREATE OR ALTER PROCEDURE BanHang_KhoaMatHangTruocKhiBan
    @MaHoaDon        INT,
    @MaMatHang       CHAR(6),
    @SoLuongBan      INT,
    @TenNhanVien     NVARCHAR(20),
    @TonKhoLucXem    INT OUTPUT,
    @TonKhoSauKhiBan INT OUTPUT,
    @MaKetQua        INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    DECLARE @DonGia DECIMAL(12, 0)

    SET @MaKetQua = 0
    SET @TonKhoLucXem = NULL
    SET @TonKhoSauKhiBan = NULL

    SET TRANSACTION ISOLATION LEVEL READ COMMITTED

    BEGIN TRANSACTION
    BEGIN TRY
        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Bắt đầu xem tồn kho (có UPDLOCK)'

        -- Bước 1: xem tồn kho và giữ luôn khóa U trên dòng mặt hàng
        SELECT @TonKhoLucXem = SoLuongTonKho, @DonGia = DonGia
        FROM MatHang WITH (UPDLOCK)
        WHERE MaMatHang = @MaMatHang

        IF @TonKhoLucXem IS NULL
        BEGIN
            PRINT N'Không tìm thấy mặt hàng ' + @MaMatHang
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Xem tồn kho = '
              + CAST(@TonKhoLucXem AS VARCHAR(10)) + N', đang tư vấn khách'

        -- Bước 2: tư vấn khách
        WAITFOR DELAY '00:00:15'

        -- Bước 3: kiểm tra đủ hàng
        IF @TonKhoLucXem < @SoLuongBan
        BEGIN
            PRINT N'[' + @TenNhanVien + N'] Không đủ hàng để bán'
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        -- Bước 4: ghi như thủ tục 1, an toàn vì không ai sửa được dòng này khi mình giữ khóa U
        SET @TonKhoSauKhiBan = @TonKhoLucXem - @SoLuongBan

        UPDATE MatHang
        SET SoLuongTonKho = @TonKhoSauKhiBan
        WHERE MaMatHang = @MaMatHang

        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Ghi tồn kho = '
              + CAST(@TonKhoLucXem AS VARCHAR(10)) + N' - ' + CAST(@SoLuongBan AS VARCHAR(10))
              + N' = ' + CAST(@TonKhoSauKhiBan AS VARCHAR(10))

        -- Bước 5: lập hóa đơn
        INSERT INTO HoaDon (MaHoaDon, TongTien)
        VALUES (@MaHoaDon, @SoLuongBan * @DonGia)

        INSERT INTO ChiTietHoaDon (MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan)
        VALUES (@MaHoaDon, @MaMatHang, @SoLuongBan, @DonGia)
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()
        SET @TonKhoSauKhiBan = NULL
        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] LỖI '
              + CAST(ERROR_NUMBER() AS VARCHAR(10)) + N': ' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
        RETURN
    END CATCH

    COMMIT TRANSACTION
    PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] COMMIT hóa đơn '
          + CAST(@MaHoaDon AS VARCHAR(10))
END
GO

-- Thủ tục 3 (cách sửa 2): trừ thẳng vào tồn kho HIỆN TẠI bằng 1 câu UPDATE có điều kiện
-- Vẫn xem tồn kho để báo khách, nhưng KHÔNG dùng số đã xem để ghi
CREATE OR ALTER PROCEDURE BanHang_TruThangVaoTonKho
    @MaHoaDon        INT,
    @MaMatHang       CHAR(6),
    @SoLuongBan      INT,
    @TenNhanVien     NVARCHAR(20),
    @TonKhoLucXem    INT OUTPUT,     -- chỉ để báo khách
    @TonKhoSauKhiBan INT OUTPUT,     -- tồn kho sau khi trừ
    @MaKetQua        INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    DECLARE @DonGia DECIMAL(12, 0)

    SET @MaKetQua = 0
    SET @TonKhoLucXem = NULL
    SET @TonKhoSauKhiBan = NULL

    SET TRANSACTION ISOLATION LEVEL READ COMMITTED

    BEGIN TRANSACTION
    BEGIN TRY
        -- Bước 1: xem tồn kho để báo khách (đọc xong là nhả khóa S)
        SELECT @TonKhoLucXem = SoLuongTonKho, @DonGia = DonGia
        FROM MatHang
        WHERE MaMatHang = @MaMatHang

        IF @TonKhoLucXem IS NULL
        BEGIN
            PRINT N'Không tìm thấy mặt hàng ' + @MaMatHang
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Xem tồn kho = '
              + CAST(@TonKhoLucXem AS VARCHAR(10)) + N', đang tư vấn khách'

        -- Bước 2: tư vấn khách
        WAITFOR DELAY '00:00:15'

        -- Bước 3: trừ thẳng trên số đang có trong bảng, chỉ trừ khi còn đủ hàng
        UPDATE MatHang
        SET SoLuongTonKho = SoLuongTonKho - @SoLuongBan
        WHERE MaMatHang = @MaMatHang AND SoLuongTonKho >= @SoLuongBan

        IF @@ROWCOUNT = 0
        BEGIN
            PRINT N'[' + @TenNhanVien + N'] Tồn kho hiện tại không đủ để bán'
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        -- Đọc lại số vừa ghi để trả ra (mình đang giữ khóa X nên không ai sửa chen vào được)
        SELECT @TonKhoSauKhiBan = SoLuongTonKho
        FROM MatHang
        WHERE MaMatHang = @MaMatHang

        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Trừ thẳng '
              + CAST(@SoLuongBan AS VARCHAR(10)) + N', tồn kho còn ' + CAST(@TonKhoSauKhiBan AS VARCHAR(10))

        -- Bước 4: lập hóa đơn
        INSERT INTO HoaDon (MaHoaDon, TongTien)
        VALUES (@MaHoaDon, @SoLuongBan * @DonGia)

        INSERT INTO ChiTietHoaDon (MaHoaDon, MaMatHang, SoLuongMua, DonGiaBan)
        VALUES (@MaHoaDon, @MaMatHang, @SoLuongBan, @DonGia)
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()
        SET @TonKhoSauKhiBan = NULL
        PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] LỖI '
              + CAST(ERROR_NUMBER() AS VARCHAR(10)) + N': ' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
        RETURN
    END CATCH

    COMMIT TRANSACTION
    PRINT N'[' + @TenNhanVien + N' ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] COMMIT hóa đơn '
          + CAST(@MaHoaDon AS VARCHAR(10))
END
GO

-- Kiểm tra: phải thấy đủ 3 thủ tục
SELECT name AS TenThuTuc
FROM sys.procedures
WHERE name IN ('BanHang_GhiTonTheoSoDaXem', 'BanHang_KhoaMatHangTruocKhiBan', 'BanHang_TruThangVaoTonKho')
GO
