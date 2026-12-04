-- TH2: kiểm tra tồn kho cuối. Chạy sau mỗi lượt. Dự kiến 10, "Tồn kho đúng".
USE LongChau_Locking
GO

DECLARE @TonKhoMongDoi INT = 10   -- 0 ban đầu + 10 NV2 nhập
DECLARE @TonKhoThucTe  INT

SELECT @TonKhoThucTe = SoLuongTonKho
FROM MatHang
WHERE MaMatHang = 'MH0002'

SELECT 'MH0002'       AS MaMatHang,
       @TonKhoThucTe  AS TonKho_Cuoi,
       @TonKhoMongDoi AS TonKho_MongDoi,
       CASE WHEN @TonKhoThucTe = @TonKhoMongDoi
            THEN N'Tồn kho đúng'
            ELSE N'Tồn kho sai'
       END            AS KetLuan
GO
