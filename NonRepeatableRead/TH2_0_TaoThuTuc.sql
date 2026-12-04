/*
  TH2_0_TaoThuTuc.sql - TH2 Nhập bổ sung hàng (non-repeatable read)
  Mục đích : Tạo thủ tục NV1 (TraCuuTonKhoRoiKiemTraLai) và NV2 (NhapBoSungHang)
*/
USE LongChau_Locking
GO

-- NV1: đọc tồn kho, chờ 15 giây, đọc lại trong cùng giao tác
CREATE OR ALTER PROCEDURE TraCuuTonKhoRoiKiemTraLai
    @MaMatHang    CHAR(6),
    @MucCoLap     VARCHAR(20),
    @TonKhoLanDau INT OUTPUT,
    @TonKhoLanSau INT OUTPUT,
    @MaKetQua     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    SET @MaKetQua = 0
    SET @TonKhoLanDau = NULL
    SET @TonKhoLanSau = NULL

    -- Đặt mức cô lập trước khi mở giao tác
    IF @MucCoLap = 'READ COMMITTED'       SET TRANSACTION ISOLATION LEVEL READ COMMITTED
    ELSE IF @MucCoLap = 'REPEATABLE READ' SET TRANSACTION ISOLATION LEVEL REPEATABLE READ
    ELSE IF @MucCoLap = 'SNAPSHOT'        SET TRANSACTION ISOLATION LEVEL SNAPSHOT
    ELSE
    BEGIN
        PRINT N'Mức cô lập không hợp lệ'
        SET @MaKetQua = -1
        RETURN
    END

    BEGIN TRANSACTION
    BEGIN TRY
        -- Đọc lần 1
        SELECT @TonKhoLanDau = SoLuongTonKho FROM MatHang WHERE MaMatHang = @MaMatHang

        -- Không có dòng nào thì biến vẫn là NULL: sai mã mặt hàng, dừng lại
        IF @TonKhoLanDau IS NULL
        BEGIN
            PRINT N'[NV1] Không tìm thấy mặt hàng ' + @MaMatHang
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        PRINT N'[NV1 ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Đọc lần 1 = '
              + CAST(@TonKhoLanDau AS VARCHAR(10)) + N', mời khách chờ'

        WAITFOR DELAY '00:00:15'

        -- Đọc lần 2
        SELECT @TonKhoLanSau = SoLuongTonKho FROM MatHang WHERE MaMatHang = @MaMatHang
        PRINT N'[NV1 ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Đọc lần 2 = '
              + CAST(@TonKhoLanSau AS VARCHAR(10))

        IF @TonKhoLanDau <> @TonKhoLanSau
            PRINT N'=> CÓ non-repeatable read'
        ELSE
            PRINT N'=> KHÔNG có non-repeatable read'
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()
        PRINT N'[NV1] LỖI: ' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
        RETURN
    END CATCH

    COMMIT TRANSACTION
    PRINT N'[NV1 ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] COMMIT'
END
GO

-- NV2: nhập thêm hàng vào tồn kho (luôn dùng READ COMMITTED)
CREATE OR ALTER PROCEDURE NhapBoSungHang
    @MaMatHang        CHAR(6),
    @SoLuongNhap      INT,
    @TonKhoSauKhiNhap INT OUTPUT,
    @MaKetQua         INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    SET @MaKetQua = 0
    SET @TonKhoSauKhiNhap = NULL
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED

    BEGIN TRANSACTION
    BEGIN TRY
        PRINT N'[NV2 ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Bắt đầu nhập '
              + CAST(@SoLuongNhap AS VARCHAR(10)) + N' sản phẩm'

        -- Cộng số lượng nhập vào tồn kho
        UPDATE MatHang
        SET SoLuongTonKho = SoLuongTonKho + @SoLuongNhap
        WHERE MaMatHang = @MaMatHang

        -- UPDATE không sửa được dòng nào: sai mã mặt hàng, không có gì để nhập
        IF @@ROWCOUNT = 0
        BEGIN
            PRINT N'[NV2] Không tìm thấy mặt hàng ' + @MaMatHang
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END

        SELECT @TonKhoSauKhiNhap = SoLuongTonKho FROM MatHang WHERE MaMatHang = @MaMatHang
        PRINT N'[NV2 ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] Đã nhập xong, tồn kho = '
              + CAST(@TonKhoSauKhiNhap AS VARCHAR(10))
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()
        PRINT N'[NV2] LỖI: ' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION
        RETURN
    END CATCH

    COMMIT TRANSACTION
    PRINT N'[NV2 ' + CONVERT(VARCHAR(8), GETDATE(), 108) + N'] COMMIT'
END
GO
