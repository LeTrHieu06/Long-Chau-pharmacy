-- Script theo dõi khóa dùng chung, chạy ở cửa sổ thứ ba trong lúc NV1 hoặc NV2 đang chờ.
-- Các tình huống đều chạy trong LongChau_Locking; riêng DR03 của TH1 thì đổi dòng dưới thành LongChau_RCSI.
USE LongChau_Locking;
GO

/* Tìm các phiên đang phải chờ khóa và phiên đang chặn chúng

Ví dụ kết quả

PhienDangCho  PhienDangChan  LoaiCho  ThoiGianCho_ms  ThoiDiemBatDauCho    MucCoLap
------------  -------------  -------  --------------  -------------------  --------------
58            54             LCK_M_X  3200            2026-12-04 10:15:03  READ COMMITTED

*/
SELECT session_id AS PhienDangCho,
       blocking_session_id AS PhienDangChan,
       wait_type AS LoaiCho,
       wait_time AS ThoiGianCho_ms,
       DATEADD(millisecond, -wait_time, SYSDATETIME()) AS ThoiDiemBatDauCho,
       CASE transaction_isolation_level
           WHEN 1 THEN 'READ UNCOMMITTED'
           WHEN 2 THEN 'READ COMMITTED'
           WHEN 3 THEN 'REPEATABLE READ'
           WHEN 4 THEN 'SERIALIZABLE'
           WHEN 5 THEN 'SNAPSHOT'
           ELSE 'UNSPECIFIED'
       END AS MucCoLap
FROM sys.dm_exec_requests
WHERE database_id = DB_ID()
  AND blocking_session_id > 0
  AND wait_type LIKE 'LCK[_]M[_]%'
-- Phiên bắt đầu chờ sớm nhất xếp lên trước
ORDER BY ThoiDiemBatDauCho ASC, session_id ASC;

/* Với từng phiên, liệt kê các khóa đang giữ hoặc đang chờ: khóa trên đối tượng nào, chế độ khóa, trạng thái.

Ví dụ kết quả

MaPhien  TenBang  TenChiMuc          LoaiTaiNguyen  CheDoKhoa  TrangThai
-------  -------  -----------------  -------------  ---------  ---------
54       NULL     NULL               DATABASE       S          GRANT
54       HoaDon   NULL               OBJECT         IS         GRANT
54       HoaDon   IX_HoaDon_NgayLap  PAGE           IS         GRANT
54       HoaDon   IX_HoaDon_NgayLap  KEY            RangeS-S   GRANT
58       HoaDon   NULL               OBJECT         IX         GRANT
58       HoaDon   IX_HoaDon_NgayLap  KEY            RangeI-N   WAIT

Mã phiên, chế độ khóa và trạng thái của mỗi yêu cầu khóa lấy trực tiếp từ sys.dm_tran_locks.
Tên bảng và tên chỉ mục được tra theo resource_type như sau:

  OBJECT (bảng)           -> resource_associated_entity_id chính là object_id. Tên chỉ mục để NULL.
  KEY / PAGE / RID / HOBT -> so resource_associated_entity_id với sys.partitions.hobt_id,
                             lấy object_id và index_id từ dòng khớp.

  object_id               -> sys.tables.name (tên bảng)
  object_id và index_id   -> sys.indexes.name (tên chỉ mục)
  Nếu không tra được tên thì vẫn hiện dòng khóa đó, tên để NULL.
*/
SELECT sys_locks.request_session_id AS MaPhien,
       sys_tables.name AS TenBang,
       sys_indexes.name AS TenChiMuc,
       sys_locks.resource_type AS LoaiTaiNguyen,
       sys_locks.request_mode AS CheDoKhoa,
       sys_locks.request_status AS TrangThai
FROM sys.dm_tran_locks as sys_locks
LEFT JOIN sys.partitions as sys_partitions
    ON sys_locks.resource_type IN ('KEY', 'PAGE', 'RID', 'HOBT')
   AND sys_partitions.hobt_id = sys_locks.resource_associated_entity_id
LEFT JOIN sys.tables as sys_tables
    ON sys_tables.object_id = CASE WHEN sys_locks.resource_type = 'OBJECT'
                             THEN sys_locks.resource_associated_entity_id
                             ELSE sys_partitions.object_id END
LEFT JOIN sys.indexes as sys_indexes
    ON sys_indexes.object_id = sys_partitions.object_id
   AND sys_indexes.index_id = sys_partitions.index_id
WHERE sys_locks.resource_database_id = DB_ID()
  AND sys_locks.request_session_id > 0
  AND sys_locks.request_session_id <> @@SPID
ORDER BY MaPhien, TenBang, TenChiMuc, CheDoKhoa;
