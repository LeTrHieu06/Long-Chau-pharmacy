/*=============================================================================
  DonDep_XoaCSDL/XoaToanBo.sql
  Mục đích : Xóa hẳn 2 CSDL của đồ án sau khi quay video xong.
  CẢNH BÁO : Mất toàn bộ dữ liệu và thủ tục. Muốn chạy lại thì cài đặt lại từ
             ChuanBi_CSDL_DuLieuNen/01_TaoCSDL_VaBang.sql.
  Chạy ở   : một cửa sổ bất kỳ. Nên đóng các cửa sổ NV1, NV2 trước khi chạy.
=============================================================================*/
USE master
GO
IF DB_ID('LongChau_Locking') IS NOT NULL
BEGIN
    ALTER DATABASE LongChau_Locking SET SINGLE_USER WITH ROLLBACK IMMEDIATE
    DROP DATABASE LongChau_Locking
    PRINT N'Đã xóa LongChau_Locking.'
END
GO
IF DB_ID('LongChau_RCSI') IS NOT NULL
BEGIN
    ALTER DATABASE LongChau_RCSI SET SINGLE_USER WITH ROLLBACK IMMEDIATE
    DROP DATABASE LongChau_RCSI
    PRINT N'Đã xóa LongChau_RCSI.'
END
GO
-- Mong đợi: không còn dòng nào
SELECT name FROM sys.databases WHERE name IN ('LongChau_Locking', 'LongChau_RCSI')
GO
