# Kết quả thực nghiệm TH1 Hủy hóa đơn

Đã chạy sáu lượt ngày 04/12/2026 theo các script ở commit `bd21d08`. Cả sáu lượt dùng cùng một instance Docker riêng, SQL Server 2022 Developer Edition (64-bit) bản `16.0.4230.2` trên Linux. NV1, NV2 và phiên theo dõi khóa kết nối độc lập bằng `sqlcmd` trong container. Dữ liệu nền của mỗi CSDL gồm 100 mặt hàng, 2.436 hóa đơn và 4.872 dòng chi tiết. Phiên đo khóa có quyền `VIEW SERVER PERFORMANCE STATE`. [Nhật ký môi trường và cài đặt](moi-truong.txt)

## Kết quả quan sát

| Cấu hình và lượt | CSDL / RCSI | SPID NV1 / NV2 | Tồn NV2 đọc | Tư vấn 10 hộp | Mã NV1 / NV2 | NV2 chạy (ms) | Tồn / hóa đơn / chi tiết cuối |
| --- | --- | --- | ---: | --- | --- | ---: | --- |
| DR01 [01](dr-01/luot-01.txt) | `LongChau_Locking` / tắt | 66 / 78 | 9 | Không đủ | 2 / 0 | 8 | 10 / 0 / 0 |
| DR01 [02](dr-01/luot-02.txt) | `LongChau_Locking` / tắt | 66 / 75 | 9 | Không đủ | 2 / 0 | 0 | 10 / 0 / 0 |
| DR02 [01](dr-02/luot-01.txt) | `LongChau_Locking` / tắt | 66 / 75 | 10 | Đủ | 2 / 0 | 12639 | 10 / 0 / 0 |
| DR02 [02](dr-02/luot-02.txt) | `LongChau_Locking` / tắt | 75 / 66 | 10 | Đủ | 2 / 0 | 12556 | 10 / 0 / 0 |
| DR03 [01](dr-03/luot-01.txt) | `LongChau_RCSI` / bật | 66 / 75 | 10 | Đủ | 2 / 0 | 4 | 10 / 0 / 0 |
| DR03 [02](dr-03/luot-02.txt) | `LongChau_RCSI` / bật | 66 / 75 | 10 | Đủ | 2 / 0 | 0 | 10 / 0 / 0 |

NV1 trả tồn tạm 9 và mã 2 sau khi hủy hóa đơn ở cả sáu lượt. NV2 trả mã 0 ở cả sáu lượt. Kiểm tra cuối được thực hiện trước khi reset lượt tiếp theo. Không quan sát thấy lỗi SQL hay sai lệch so với kỳ vọng.

## Thứ tự đọc và rollback

Bảng dùng giờ Việt Nam (UTC+7). Các file Results và Messages lưu giờ máy chủ SQL Server (UTC). Dựa trên mốc trong Messages, NV2 bắt đầu đọc khoảng 2,32–2,47 giây sau khi NV1 bắt đầu chờ.

| Cấu hình và lượt | NV1 bắt đầu chờ | NV2 bắt đầu đọc → đọc xong | NV1 bắt đầu → xong rollback |
| --- | --- | --- | --- |
| DR01 01 | 11:24:10.209 | 11:24:12.667 → 11:24:12.667 | 11:24:25.210 → 11:24:25.215 |
| DR01 02 | 11:24:25.794 | 11:24:28.215 → 11:24:28.215 | 11:24:40.795 → 11:24:40.795 |
| DR02 01 | 11:24:40.998 | 11:24:43.363 → 11:24:56.002 | 11:24:56.002 → 11:24:56.002 |
| DR02 02 | 11:24:56.411 | 11:24:58.885 → 11:25:11.432 | 11:25:11.406 → 11:25:11.406 |
| DR03 01 | 11:25:12.554 | 11:25:14.954 → 11:25:14.954 | 11:25:27.722 → 11:25:27.734 |
| DR03 02 | 11:25:28.650 | 11:25:30.971 → 11:25:30.971 | 11:25:43.651 → 11:25:43.651 |

Cả hai lượt DR01 đọc được giá trị 9 chưa commit. Ở DR03, NV2 đọc được 10 và hoàn tất phép đọc trước khi NV1 bắt đầu rollback. DR02 cũng trả 10, sau khi NV1 bắt đầu rollback và giải phóng khóa.

## Bằng chứng blocking ở DR02

| Lượt | SPID theo dõi | SPID chờ → SPID chặn | Loại chờ | Chờ tại thời điểm lấy mẫu DMV (ms) | NV2 chạy (ms) |
| --- | --- | --- | --- | ---: | ---: |
| [01](dr-02/luot-01.txt) | 76 | 75 → 66 | `LCK_M_S` | 1456 | 12639 |
| [02](dr-02/luot-02.txt) | 79 | 66 → 75 | `LCK_M_S` | 1376 | 12556 |

Ở cả hai mẫu, NV2 có yêu cầu khóa `S` ở trạng thái `WAIT`, còn NV1 giữ khóa `X` ở trạng thái `GRANT`. Cả hai dòng đều chỉ tới tài nguyên `KEY` trên `MatHang.PK_MatHang`. Cột DMV ghi thời gian chờ đã tích lũy lúc lấy mẫu. Cột NV2 ghi thời lượng từ lúc script bắt đầu đến lúc thủ tục tra cứu kết thúc.
