
/*　待機イベント察知

アウトプットサンプル

PhienDangCho  PhienDangChan  LoaiCho  ThoiGianCho_ms  MucCoLapCuaPhienCho
------------  -------------  -------  --------------  -------------------
58            54             LCK_M_X  3200            READ COMMITTED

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
-- ロック待ちの開始時刻が早い順に並べる
ORDER BY ThoiDiemBatDauCho ASC, session_id ASC;

/* セッションごとにロックの対象、モード、状態を表示する。

アウトプットサンプル

MaPhien  TenBang  TenChiMuc          LoaiTaiNguyen  CheDoKhoa  TrangThai
-------  -------  -----------------  -------------  ---------  ---------
54       NULL     NULL               DATABASE       S          GRANT
54       HoaDon   NULL               OBJECT         IS         GRANT
54       HoaDon   IX_HoaDon_NgayLap  PAGE           IS         GRANT
54       HoaDon   IX_HoaDon_NgayLap  KEY            RangeS-S   GRANT
58       HoaDon   NULL               OBJECT         IX         GRANT
58       HoaDon   IX_HoaDon_NgayLap  KEY            RangeI-N   WAIT

ロック要求ごとに、セッションID・ロックモード・状態は sys.dm_tran_locks から直接取得する。
テーブル名とインデックス名は、resource_type に応じて次のように調べる。

  OBJECT（テーブル） → resource_associated_entity_id がそのまま object_id。インデックス名は NULL。
  KEY / PAGE / RID / HOBT → resource_associated_entity_id を sys.partitions.hobt_id と照合し、
                            一致した行から object_id と index_id を取得する。

  object_id → sys.tables.name（テーブル名）
  object_id と index_id → sys.indexes.name（インデックス名）
  対応する名前が見つからない場合もロック行を表示し、その名前は NULL とする。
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
