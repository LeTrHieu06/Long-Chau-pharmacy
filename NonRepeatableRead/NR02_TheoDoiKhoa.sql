USE LongChau_Locking
GO

SELECT request_session_id AS PhienLamViec,
       CASE WHEN request_status = 'GRANT' THEN N'NV1 (đang giữ khóa)'
            ELSE N'NV2 (đang chờ khóa)' END AS NhanVien,
       request_mode   AS LoaiKhoa,
       request_status AS TrangThai,
       resource_description AS DongBiKhoa
FROM sys.dm_tran_locks
WHERE resource_database_id = DB_ID()
  AND resource_type = 'KEY'
ORDER BY request_status
GO
