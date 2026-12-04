-- Đo tempdb: dung lượng version store. Chạy 3 lần: trước, khi báo cáo còn mở, ~1 phút sau COMMIT.
USE LongChau_Locking
GO

-- Dung lượng version store của CSDL này và của cả tempdb
SELECT CONVERT(VARCHAR(8), GETDATE(), 108) AS ThoiDiemDo,
       (SELECT ISNULL(SUM(reserved_space_kb), 0)
        FROM sys.dm_tran_version_store_space_usage
        WHERE database_id = DB_ID())              AS VersionStore_CSDL_KB,
       (SELECT SUM(version_store_reserved_page_count) * 8
        FROM tempdb.sys.dm_db_file_space_usage)   AS VersionStore_Tempdb_KB

-- Giao tác SNAPSHOT đang mở (giữ các phiên bản cũ chưa được dọn)
SELECT session_id                AS PhienLamViec,
       elapsed_time_seconds      AS DaMo_giay,
       is_snapshot               AS LaSnapshot
FROM sys.dm_tran_active_snapshot_database_transactions
GO
