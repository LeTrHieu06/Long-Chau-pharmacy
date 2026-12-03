/*=============================================================================
  01_TaoCSDL_VaBang.sql
  Mục đích : Tạo 2 CSDL có lược đồ GIỐNG HỆT nhau, chỉ khác tùy chọn đọc:

     CSDL               READ_COMMITTED_SNAPSHOT   ALLOW_SNAPSHOT_ISOLATION   Dùng cho
     -----------------  ------------------------  -------------------------  -----------------------------
     LongChau_Locking   OFF (READ COMMITTED       ON  (cho phép chạy         TH1 (DR01, DR02), TH2, TH3,
                        dùng KHÓA)                mức SNAPSHOT)              TH4, đo tempdb
     LongChau_RCSI      ON  (READ COMMITTED       OFF                        TH1 (DR03)
                        đọc PHIÊN BẢN)

  Vì sao tách 2 CSDL?
     - Bật/tắt READ_COMMITTED_SNAPSHOT phải ngắt mọi kết nối vào CSDL. Tách 2 CSDL
       thì không phải bật/tắt qua lại giữa các lần quay video.
     - Cùng một thủ tục, cùng mức READ COMMITTED, chạy ở 2 CSDL sẽ cho thấy ngay
       khác biệt giữa "đọc bằng khóa" và "đọc phiên bản" (mục 5.3 của báo cáo).

  CẢNH BÁO : Script XÓA 2 CSDL này nếu đã tồn tại (để cài lại từ đầu).
  Chạy ở   : một cửa sổ bất kỳ, bấm F5 một lần. Sau đó chạy 02_ThemDuLieu.sql.
=============================================================================*/
USE master
GO

-------------------------------------------------------------------------------
-- 1. Xóa CSDL cũ (nếu có). SINGLE_USER ... ROLLBACK IMMEDIATE ngắt các kết nối
--    còn mở vào CSDL đó (ví dụ cửa sổ NV1/NV2 của lần chạy trước).
-------------------------------------------------------------------------------
IF DB_ID('LongChau_Locking') IS NOT NULL
BEGIN
    ALTER DATABASE LongChau_Locking SET SINGLE_USER WITH ROLLBACK IMMEDIATE
    DROP DATABASE LongChau_Locking
END
GO
IF DB_ID('LongChau_RCSI') IS NOT NULL
BEGIN
    ALTER DATABASE LongChau_RCSI SET SINGLE_USER WITH ROLLBACK IMMEDIATE
    DROP DATABASE LongChau_RCSI
END
GO

-------------------------------------------------------------------------------
-- 2. Tạo 2 CSDL và đặt tùy chọn
-------------------------------------------------------------------------------
CREATE DATABASE LongChau_Locking
GO
CREATE DATABASE LongChau_RCSI
GO

-- CSDL 1: READ COMMITTED đọc bằng khóa; cho phép mức SNAPSHOT
ALTER DATABASE LongChau_Locking SET READ_COMMITTED_SNAPSHOT OFF WITH ROLLBACK IMMEDIATE
ALTER DATABASE LongChau_Locking SET ALLOW_SNAPSHOT_ISOLATION ON
GO
-- CSDL 2: bật RCSI (READ COMMITTED đọc phiên bản đã COMMIT gần nhất)
ALTER DATABASE LongChau_RCSI SET READ_COMMITTED_SNAPSHOT ON WITH ROLLBACK IMMEDIATE
ALTER DATABASE LongChau_RCSI SET ALLOW_SNAPSHOT_ISOLATION OFF
GO
-- Tắt ADR (Accelerated Database Recovery) để phiên bản dòng được lưu trong
-- version store của tempdb như phần lý thuyết 2.4 mô tả (mặc định đã OFF,
-- đặt rõ để mọi máy giống nhau). Lệnh này chỉ có từ SQL Server 2019.
ALTER DATABASE LongChau_Locking SET ACCELERATED_DATABASE_RECOVERY = OFF
ALTER DATABASE LongChau_RCSI SET ACCELERATED_DATABASE_RECOVERY = OFF
GO

-------------------------------------------------------------------------------
-- 3. Tạo bảng trong LongChau_Locking
-------------------------------------------------------------------------------
USE LongChau_Locking
GO
CREATE TABLE MatHang
(
    MaMatHang     CHAR(6)        NOT NULL,
    TenMatHang    NVARCHAR(150)  NOT NULL,
    DonGia        DECIMAL(12, 0) NOT NULL,
    SoLuongTonKho INT            NOT NULL,
    CONSTRAINT PK_MatHang PRIMARY KEY (MaMatHang),
    CONSTRAINT UQ_MatHang_TenMatHang UNIQUE (TenMatHang),
    CONSTRAINT CK_MatHang_MaMatHang CHECK (MaMatHang LIKE 'MH[0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_MatHang_DonGia CHECK (DonGia > 0),
    CONSTRAINT CK_MatHang_SoLuongTonKho CHECK (SoLuongTonKho >= 0)   -- không cho tồn kho âm
)
GO
CREATE TABLE HoaDon
(
    MaHoaDon INT            NOT NULL,
    NgayLap  DATETIME2(0)   NOT NULL CONSTRAINT DF_HoaDon_NgayLap DEFAULT SYSDATETIME(),
    TongTien DECIMAL(14, 0) NOT NULL,
    CONSTRAINT PK_HoaDon PRIMARY KEY (MaHoaDon),
    CONSTRAINT CK_HoaDon_TongTien CHECK (TongTien >= 0)
)
GO
CREATE TABLE ChiTietHoaDon
(
    MaHoaDon   INT            NOT NULL,
    MaMatHang  CHAR(6)        NOT NULL,
    SoLuongMua INT            NOT NULL,
    DonGiaBan  DECIMAL(12, 0) NOT NULL,
    CONSTRAINT PK_ChiTietHoaDon PRIMARY KEY (MaHoaDon, MaMatHang),
    CONSTRAINT FK_ChiTietHoaDon_HoaDon FOREIGN KEY (MaHoaDon) REFERENCES HoaDon (MaHoaDon),
    CONSTRAINT FK_ChiTietHoaDon_MatHang FOREIGN KEY (MaMatHang) REFERENCES MatHang (MaMatHang),
    CONSTRAINT CK_ChiTietHoaDon_SoLuongMua CHECK (SoLuongMua > 0),
    CONSTRAINT CK_ChiTietHoaDon_DonGiaBan CHECK (DonGiaBan > 0)
)
GO
-- Chỉ mục phủ cho truy vấn "tổng hợp hóa đơn trong ngày" của TH4.
-- Nhờ chỉ mục này, ở mức SERIALIZABLE SQL Server chỉ khóa PHẠM VI NGÀY được đọc
-- (khóa RangeS-S trên IX_HoaDon_NgayLap) chứ không khóa cả bảng.
CREATE NONCLUSTERED INDEX IX_HoaDon_NgayLap ON HoaDon (NgayLap) INCLUDE (TongTien)
GO

-------------------------------------------------------------------------------
-- 4. Tạo bảng trong LongChau_RCSI (giống hệt mục 3)
-------------------------------------------------------------------------------
USE LongChau_RCSI
GO
CREATE TABLE MatHang
(
    MaMatHang     CHAR(6)        NOT NULL,
    TenMatHang    NVARCHAR(150)  NOT NULL,
    DonGia        DECIMAL(12, 0) NOT NULL,
    SoLuongTonKho INT            NOT NULL,
    CONSTRAINT PK_MatHang PRIMARY KEY (MaMatHang),
    CONSTRAINT UQ_MatHang_TenMatHang UNIQUE (TenMatHang),
    CONSTRAINT CK_MatHang_MaMatHang CHECK (MaMatHang LIKE 'MH[0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_MatHang_DonGia CHECK (DonGia > 0),
    CONSTRAINT CK_MatHang_SoLuongTonKho CHECK (SoLuongTonKho >= 0)
)
GO
CREATE TABLE HoaDon
(
    MaHoaDon INT            NOT NULL,
    NgayLap  DATETIME2(0)   NOT NULL CONSTRAINT DF_HoaDon_NgayLap DEFAULT SYSDATETIME(),
    TongTien DECIMAL(14, 0) NOT NULL,
    CONSTRAINT PK_HoaDon PRIMARY KEY (MaHoaDon),
    CONSTRAINT CK_HoaDon_TongTien CHECK (TongTien >= 0)
)
GO
CREATE TABLE ChiTietHoaDon
(
    MaHoaDon   INT            NOT NULL,
    MaMatHang  CHAR(6)        NOT NULL,
    SoLuongMua INT            NOT NULL,
    DonGiaBan  DECIMAL(12, 0) NOT NULL,
    CONSTRAINT PK_ChiTietHoaDon PRIMARY KEY (MaHoaDon, MaMatHang),
    CONSTRAINT FK_ChiTietHoaDon_HoaDon FOREIGN KEY (MaHoaDon) REFERENCES HoaDon (MaHoaDon),
    CONSTRAINT FK_ChiTietHoaDon_MatHang FOREIGN KEY (MaMatHang) REFERENCES MatHang (MaMatHang),
    CONSTRAINT CK_ChiTietHoaDon_SoLuongMua CHECK (SoLuongMua > 0),
    CONSTRAINT CK_ChiTietHoaDon_DonGiaBan CHECK (DonGiaBan > 0)
)
GO
CREATE NONCLUSTERED INDEX IX_HoaDon_NgayLap ON HoaDon (NgayLap) INCLUDE (TongTien)
GO

-------------------------------------------------------------------------------
-- 5. Xem lại tùy chọn của 2 CSDL (kết quả mong đợi ghi ở cột bên phải)
-------------------------------------------------------------------------------
SELECT name                          AS TenCSDL,
       is_read_committed_snapshot_on AS RCSI_Bat,            -- Locking: 0 | RCSI: 1
       snapshot_isolation_state_desc AS ChoPhepSnapshot,     -- Locking: ON | RCSI: OFF
       is_accelerated_database_recovery_on AS ADR_Bat        -- cả hai: 0
FROM sys.databases
WHERE name IN ('LongChau_Locking', 'LongChau_RCSI')
GO
