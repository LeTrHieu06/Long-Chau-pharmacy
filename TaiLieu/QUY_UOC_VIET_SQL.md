# Quy ước viết SQL dùng chung cho nhóm

Tài liệu này là quy ước chung cho cả bốn tình huống. Nhật Minh phụ trách TH1 (thư mục `DirtyRead`), Hiếu phụ trách TH2 (`NonRepeatableRead`) và phần đo tempdb (`ChiPhiTempdb`), Nguyên phụ trách TH3 (`LostUpdate`) và Ngạn phụ trách TH4 (`PhantomRead`) cùng script theo dõi khóa (`utils`). Mục 5 và mục 6 ghi theo code đang có trong repo.

Đồ án lý thuyết không giới hạn cách viết SQL. Nhóm vẫn tự nguyện theo quy ước của thầy hướng dẫn thực hành, để code giống cách học trên lớp và mỗi thành viên dễ giải thích khi vấn đáp.

## 1. Quy ước của thầy và cách gói áp dụng

| Quy ước | Cách áp dụng khi viết các thực nghiệm |
|---|---|
| Không dùng function | Không có `CREATE FUNCTION` nào. Chỉ dùng hàm có sẵn của SQL Server như trong slide: `GETDATE`, `SYSDATETIME`, `CAST`, `CONVERT`, `DATEADD`, `DATEDIFF`, `ISNULL`, `ERROR_NUMBER`, `ERROR_MESSAGE` |
| Không gọi thủ tục lồng nhau | Không thủ tục nào chứa `EXEC`. Mỗi thủ tục làm trọn một nghiệp vụ. Vòng thử lại của LU07 nằm trong **script gọi**, không nằm trong thủ tục |
| Tên thủ tục, tên biến dễ hiểu, sát nghiệp vụ | Đọc tên là biết nó làm gì hoặc chứa gì; quy tắc và danh sách ở mục 4 và 5 |
| Trả kết quả qua tham số OUTPUT | Mọi thủ tục trả `@MaKetQua` cùng các giá trị cần xem (`@TonKhoDocDuoc`, `@TonKhoLanDau`, ...); script gọi in chúng ra bằng `SELECT` |
| Khung giao tác `BEGIN TRAN` + `TRY/CATCH` | Theo đúng khung trong slide (mục 2) |
| `SET TRANSACTION ISOLATION LEVEL` đặt trong thủ tục | Mức cô lập được chọn **bên trong** thủ tục qua tham số `@MucCoLap`, hoặc ghi cố định (`BanHang_KhoaMatHangTruocKhiBan`, `LapBaoCaoBangGia`). Riêng TH4, giao tác của NV1 được mở trong script nên mức cô lập đặt ở đầu script NV1 và được trả về READ COMMITTED ở cuối script |
| `WAITFOR DELAY` để tạo xen kẽ giữa 2 giao tác | Mọi thủ tục thí nghiệm chờ `'00:00:15'` giữa bước đọc và bước ghi (hoặc giữa 2 lần đọc) |
| Gợi ý khóa dạng `WITH (UPDLOCK)` | `BanHang_KhoaMatHangTruocKhiBan` |

Gói không dùng cursor. Cursor là yêu cầu riêng của đồ án thực hành, không cần cho các tình huống của Topic 1.

## 2. Khung thủ tục dùng chung

```sql
CREATE PROCEDURE TenViecNghiepVu            -- ví dụ: NhapBoSungHang
    @MaMatHang          CHAR(6),            -- các tham số vào
    @MucCoLap           VARCHAR(20),
    @ThoiGianTuVanKhach CHAR(8),            -- thời gian chờ, đặt tên theo việc đang chờ
    @TenNhanVien        NVARCHAR(20),
    @TonKhoLucXem       INT OUTPUT,         -- các giá trị trả ra
    @MaKetQua           INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON
    SET @MaKetQua = 0

    -- (1) Đặt mức cô lập TRƯỚC khi mở giao tác
    IF @MucCoLap = 'READ COMMITTED' SET TRANSACTION ISOLATION LEVEL READ COMMITTED
    ELSE IF ...
    ELSE
    BEGIN
        PRINT N'Mức cô lập không hợp lệ'
        SET @MaKetQua = -1
        RETURN
    END

    BEGIN TRANSACTION
    BEGIN TRY
        -- đọc / WAITFOR / kiểm tra nghiệp vụ / ghi
        IF <vi phạm nghiệp vụ>
        BEGIN
            PRINT N'...'
            SET @MaKetQua = 1
            ROLLBACK TRANSACTION
            RETURN
        END
    END TRY
    BEGIN CATCH
        SET @MaKetQua = ERROR_NUMBER()          -- 1205, 3960, ...
        PRINT N'LỖI ...' + ERROR_MESSAGE()
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION   -- (2)
        RETURN                                    -- (3)
    END CATCH

    COMMIT TRANSACTION
END
GO
```

## 3. Ba điểm bổ sung so với khung trong slide, và lý do

1. **Có `RETURN` sau `ROLLBACK` trong `CATCH`**, đánh dấu (3) ở trên. Trong slide, sau `END CATCH` là lệnh `COMMIT`. Nếu thiếu `RETURN`, khi đã ROLLBACK trong `CATCH`, chương trình chạy tiếp xuống `COMMIT` và báo lỗi 3902 (COMMIT không có BEGIN TRANSACTION tương ứng).
2. **Kiểm tra `@@TRANCOUNT > 0` trước khi ROLLBACK trong `CATCH`**, đánh dấu (2). Với lỗi 1205 (deadlock) và 3960 (xung đột SNAPSHOT), SQL Server có thể đã tự hủy giao tác trước khi vào `CATCH`. Gọi ROLLBACK khi không còn giao tác sẽ sinh thêm lỗi 3903.
3. **Đặt mức cô lập trước `BEGIN TRANSACTION`**, đánh dấu (1). Slide đặt sau `BEGIN TRAN`; với READ UNCOMMITTED đến SERIALIZABLE vẫn chạy được, nhưng với SNAPSHOT, đổi mức sau khi giao tác đã truy cập dữ liệu sẽ gây lỗi 3951. Đặt trước là cách an toàn cho mọi mức. Lệnh `SET TRANSACTION ISOLATION LEVEL` trong thủ tục chỉ có hiệu lực tới khi thủ tục kết thúc, sau đó phiên quay về mức trước đó.

Về thông báo: gói dùng `PRINT` như trên lớp, mỗi dòng kèm giờ dạng `[NV1 10:15:03]`. SSMS thường chỉ hiện các dòng `PRINT` khi cả lô lệnh chạy xong, nên **giờ in trong mỗi dòng** mới là bằng chứng thứ tự xen kẽ giữa NV1 và NV2. Nếu muốn dòng thông báo hiện ngay trong lúc đang chờ, có thể thay `PRINT x` bằng `RAISERROR(x, 0, 1) WITH NOWAIT`. Gói giữ `PRINT` cho giống cú pháp trên lớp.

## 4. Quy tắc đặt tên

Tên phải cho người đọc biết ngay nó làm gì hoặc chứa gì trong nghiệp vụ nhà thuốc, không cần mở code ra đoán.

| Đối tượng | Quy tắc | Nên | Không nên |
|---|---|---|---|
| Thủ tục | Động từ + đối tượng nghiệp vụ, tiếng Việt không dấu, viết hoa chữ cái đầu mỗi từ; không viết tắt, không tiền tố kỹ thuật | `NhapBoSungHang`, `TinhDoanhThuTrongNgay` | `USP_NBSH`, `sp_Update1`, `USP_TH2_NV2` |
| Nhóm thủ tục cùng một nghiệp vụ | Tên nghiệp vụ, dấu gạch dưới, rồi cách làm | `BanHang_TruThangVaoTonKho` | `BanHang2`, `BanHang_V3` |
| Tham số, biến | Danh từ nói rõ giá trị là gì và ở thời điểm nào | `@TonKhoLucXem`, `@TonKhoSauKhiBan`, `@SoLuongKhachCan` | `@a`, `@temp`, `@x1`, `@kq` |
| Thời gian chờ | Nói rõ đang chờ việc gì | `@ThoiGianTuVanKhach`, `@ThoiGianChoKhachXacNhan` | `@delay`, `@t` |
| Biến đếm vòng lặp | Nói rõ đang đếm cái gì | `@ThuTuDongChiTiet`, `@LanThu` | `@i`, `@j`, `@k` |
| Cột kết quả in ra (bí danh) | Như tên biến; thêm đơn vị nếu có | `ThoiGianChay_giay`, `TonKho_LanDau` | `col1`, `kq` |

Một số tên là thuật ngữ của chính đề tài nên được giữ nguyên: `@MucCoLap` (mức cô lập), tên mức cô lập trong tên file (`ReadCommitted`, `Snapshot`, ...), `RCSI`, `Deadlock`, `Tempdb`.

Các biến dùng chung ở mọi thủ tục:

| Biến | Chứa gì |
|---|---|
| `@TenNhanVien` | Nhãn cửa sổ đang chạy (`N'NV1'`, `N'NV2'`), dùng để in nhật ký |
| `@DauDongNhatKy` | Phần đầu mỗi dòng nhật ký, dạng `[NV1 10:15:03] ` |
| `@MucCoLap` | Mức cô lập mà giao tác trong thủ tục sẽ dùng |
| `@MaKetQua` | Mã kết quả trả về, ý nghĩa ở mục 6 |
| `@LucBatDau` | (trong script cửa sổ) thời điểm bắt đầu chạy, để tính `ThoiGianChay_giay` |

## 5. Danh sách thủ tục của cả nhóm

| Thủ tục | Tình huống | Vai trò |
|---|---|---|
| `LapHoaDonChoKhachXacNhan` | TH1 | NV1 lập hóa đơn, trừ tồn, chờ khách; khách hủy thì ROLLBACK |
| `TraCuuTonKho` | TH1 | NV2 đọc tồn kho, báo khách đủ hay không đủ hàng |
| `TraCuuTonKhoRoiKiemTraLai` | TH2 | NV1 tra tồn kho, chờ, rồi kiểm tra lại trong cùng 1 giao tác |
| `NhapBoSungHang` | TH2 | NV2 cộng hàng nhập vào tồn kho |
| `BanHang_GhiTonTheoSoDaXem` | TH3 | Xem tồn kho, tư vấn khách, rồi ghi tồn mới tính từ số đã xem lúc đầu (dễ lost update) |
| `BanHang_KhoaMatHangTruocKhiBan` | TH3 | Như trên, nhưng khóa mặt hàng ngay từ lúc xem tồn bằng `WITH (UPDLOCK)` |
| `BanHang_TruThangVaoTonKho` | TH3 | Trừ thẳng số lượng bán vào tồn kho hiện tại bằng 1 câu UPDATE có điều kiện |
| `TinhDoanhThuTrongNgay` | TH4 | Đếm số hóa đơn và tính doanh thu của một ngày; script NV1 gọi thủ tục này, chờ, rồi in chi tiết hóa đơn trong cùng một giao tác |
| `LapHoaDon` | TH4 | NV2 trừ tồn kho và lập hóa đơn với ngày lập cho trước (`@NgayLap`) |
| `LapBaoCaoBangGia` | Đo tempdb | Quản lý lập báo cáo bảng giá, giao tác SNAPSHOT kéo dài khoảng 60 giây |
| `DieuChinhGiaHangLoat` | Đo tempdb | Cập nhật giá hàng loạt để sinh phiên bản dòng; mỗi lượt tăng rồi giảm cùng mức nên giá cuối không đổi |

## 6. Ý nghĩa `@MaKetQua`

| Giá trị | Ý nghĩa |
|---|---|
| 0 | Thành công, đã COMMIT |
| 1 | Vi phạm nghiệp vụ (không đủ hàng, sai mã), đã ROLLBACK |
| 2 | Khách hủy hóa đơn, đã ROLLBACK (chỉ TH1) |
| -1 | Mức cô lập truyền vào không hợp lệ, chưa mở giao tác |
| 1205 | Bị chọn làm nạn nhân deadlock, giao tác đã bị hủy |
| 3960 | Xung đột cập nhật ở mức SNAPSHOT, giao tác đã bị hủy |
| 50001 | Cửa sổ gọi thủ tục đang có giao tác mở sẵn, thủ tục không chạy (chỉ TH1) |
| Khác | Mã lỗi SQL Server khác, xem tab Messages |

Thủ tục `LapHoaDon` của TH4 không trả `@MaKetQua` mà trả `@Commit` (1 là đã COMMIT, 0 là chưa); mã lỗi nếu có được in ở tab Messages.

## 7. Quy ước dữ liệu và tên file

- Mã hóa đơn từ 9000 trở lên dành cho thí nghiệm: TH1 dùng 9100..9199, TH3 dùng 9300..9399, TH4 dùng 9400..9499. Script Reset của từng tình huống chỉ xóa đúng khoảng của mình.
- Mỗi tình huống dùng một mặt hàng riêng (MH0001..MH0004), nên chạy tình huống này không làm sai dữ liệu tình huống khác.
- Tên file: `THx_0_TaoThuTuc`, `THx_1_Reset`, `THx_2_KiemTra`, và `<mã cấu hình>_<mức cô lập hoặc cách làm>_NV1_<việc NV1 làm>` và `..._NV2_<việc NV2 làm>`, ví dụ `NR02_RepeatableRead_NV2_NhapBoSungHang`. Mã cấu hình: DR (dirty read), NR (non-repeatable read), LU (lost update), PR (phantom read), CP (chi phí tempdb).
- Mọi file `.sql` lưu dạng UTF-8 có BOM để SSMS hiển thị đúng tiếng Việt.
