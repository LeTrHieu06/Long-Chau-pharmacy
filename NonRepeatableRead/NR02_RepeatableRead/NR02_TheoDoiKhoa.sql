/*
  NR02_TheoDoiKhoa.sql - TH2, cấu hình NR02 (NV1 dùng REPEATABLE READ)
  Cách chạy : mở cửa sổ thứ ba, chạy file này TRONG LÚC NV2 đang chờ
  Dự kiến   : NV1 giữ khóa S trên dòng MH0002; NV2 có khóa U đã được cấp và một yêu cầu khóa X chưa được cấp
*/
USE LongChau_Locking
GO

-- Phiên nào còn một yêu cầu khóa chưa được cấp thì phiên đó là NV2 (đang phải chờ), phiên còn lại là NV1.
-- Gắn nhãn theo phiên chứ không theo từng dòng khóa, vì NV2 cũng có dòng khóa đã được cấp (khóa U).
SELECT request_session_id AS PhienLamViec,
       CASE WHEN request_session_id IN (SELECT request_session_id
                                        FROM sys.dm_tran_locks
                                        WHERE resource_database_id = DB_ID()
                                          AND resource_type = 'KEY'
                                          AND request_status <> 'GRANT')
            THEN N'NV2 (đang chờ khóa)'
            ELSE N'NV1 (đang giữ khóa)' END AS NhanVien,
       request_mode   AS LoaiKhoa,
       request_status AS TrangThai,
       resource_description AS DongBiKhoa
FROM sys.dm_tran_locks
WHERE resource_database_id = DB_ID()
  AND resource_type = 'KEY'
ORDER BY request_status
GO
