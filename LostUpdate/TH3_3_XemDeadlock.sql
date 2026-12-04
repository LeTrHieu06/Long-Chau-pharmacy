-- TH3: lấy đồ thị deadlock làm minh chứng. Chạy sau lượt LU02 hoặc LU03 (NV2 bị lỗi 1205).
-- SQL Server tự ghi mọi deadlock vào phiên Extended Events có sẵn tên system_health,
-- nên không cần bật gì trước. Cần quyền VIEW SERVER STATE.
-- Sự kiện có thể được ghi ra file chậm vài phút: nếu chưa thấy deadlock vừa xảy ra thì chờ rồi chạy lại.
--
-- Cách xem: bấm vào ô DoThiDeadlock để mở XML. Trong đó:
--   victim-list  = phiên bị hủy (đối chiếu với cột MaPhien ở cửa sổ NV2)
--   process-list = 2 phiên và câu lệnh đang chạy
--   resource-list = khóa mà mỗi phiên đang giữ (owner) và đang chờ (waiter)
-- Trong SSMS, lưu XML này thành file .xdl rồi mở lại sẽ ra hình đồ thị.
-- Cũng có thể xem bằng giao diện SSMS: Management > Extended Events > Sessions >
--   system_health > package0.event_file, lọc sự kiện xml_deadlock_report, tab Deadlock.

USE LongChau_Locking
-- Các hàm đọc XML bên dưới cần tùy chọn này (SSMS và VS Code bật sẵn, sqlcmd thì không)
SET QUOTED_IDENTIFIER ON
GO

SELECT TOP (5)
       CAST(event_data AS XML).value('(event/@timestamp)[1]', 'DATETIME2(0)') AS ThoiDiem_UTC,
       CAST(event_data AS XML).query('(event/data/value/deadlock)[1]')        AS DoThiDeadlock
FROM sys.fn_xe_file_target_read_file('system_health*.xel', NULL, NULL, NULL)
WHERE object_name = 'xml_deadlock_report'
ORDER BY ThoiDiem_UTC DESC
GO
