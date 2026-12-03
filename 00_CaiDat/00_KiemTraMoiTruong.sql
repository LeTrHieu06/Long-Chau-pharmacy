/*=============================================================================
  00_KiemTraMoiTruong.sql
  Mục đích : Kiểm tra phiên bản, edition và quyền TRƯỚC KHI cài đặt.
  Chạy ở   : một cửa sổ bất kỳ, bấm F5 một lần.
  Dùng cho : mục 1.3 của báo cáo (phiên bản SQL Server, giới hạn môi trường 1 máy).
  Yêu cầu  : SQL Server 2019 trở lên (Developer, Express hoặc Enterprise).
=============================================================================*/
USE master
GO

-- 1. Phiên bản và edition (chụp lại để ghi vào mục 1.3)
SELECT SERVERPROPERTY('ProductVersion') AS PhienBan,
       SERVERPROPERTY('ProductLevel')   AS GoiCapNhat,
       SERVERPROPERTY('Edition')        AS Edition,
       @@VERSION                        AS ChiTiet
GO

-- 2. Cấu hình máy chạy thực nghiệm (mọi phiên NV1, NV2 đều chạy trên cùng 1 máy)
SELECT cpu_count                 AS SoCPU_Logic,
       physical_memory_kb / 1024 AS BoNho_MB
FROM sys.dm_os_sys_info
GO

-- 3. Quyền cần có
--    + Tạo CSDL: sysadmin hoặc dbcreator.
--    + Xem khóa và phiên đang chờ (sys.dm_tran_locks, sys.dm_exec_requests): VIEW SERVER STATE.
--    Cài SQL Server trên máy cá nhân thì tài khoản cài đặt thường là sysadmin, đủ quyền.
SELECT IS_SRVROLEMEMBER('sysadmin')                       AS LaSysadmin,
       IS_SRVROLEMEMBER('dbcreator')                      AS LaDbcreator,
       HAS_PERMS_BY_NAME(NULL, NULL, 'VIEW SERVER STATE') AS CoQuyenXemKhoa
GO

-- 4. Hai CSDL của đồ án đã có chưa? (chưa có thì chạy 01_TaoCSDL_VaBang.sql)
SELECT name AS TenCSDL, create_date AS NgayTao
FROM sys.databases
WHERE name IN ('LongChau_Locking', 'LongChau_RCSI')
GO
