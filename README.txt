===============================================================================
 CSC12003 - HỆ QUẢN TRỊ CƠ SỞ DỮ LIỆU - ĐỒ ÁN LÝ THUYẾT
 TOPIC 1: TRANSACTIONS AND CONCURRENCY CONTROL (SQL SERVER)
 Bối cảnh: nhà thuốc thuộc chuỗi FPT Long Châu
 SOURCE CODE THỰC NGHIỆM: MÔI TRƯỜNG, DỮ LIỆU VÀ 4 TÌNH HUỐNG
===============================================================================

1. NỘI DUNG GÓI VÀ DANH SÁCH KỊCH BẢN
-------------------------------------------------------------------------------
Gói gồm script tạo môi trường và dữ liệu dùng chung, 4 tình huống tranh chấp
giữa hai nhân viên (NV1, NV2), phần đo chi phí tempdb và script theo dõi khóa.

  Thư mục            Nội dung                           Người làm   Mục outline
  -----------------  ---------------------------------  ----------  -----------
  ChuanBi_CSDL_...   Môi trường, 2 CSDL, dữ liệu nền    Nguyên      1.3, 3.1
  DirtyRead          TH1 Hủy hóa đơn (dirty read)       Nhật Minh   4.1, 5.3
  NonRepeatableRead  TH2 Nhập bổ sung hàng              Hiếu        4.2
  LostUpdate         TH3 Hai nhân viên cùng bán         Nguyên      4.3, 6.1
  PhantomRead        TH4 Tổng hợp hóa đơn trong ngày    Ngạn        4.4
  ChiPhiTempdb       Đo dung lượng version store        Hiếu        5.4
  utils              Script theo dõi khóa dùng chung    Ngạn        3.2, 5.2

Các cấu hình (mỗi cấu hình có một script cho NV1 và một script cho NV2):
  TH1: DR01 READ UNCOMMITTED, DR02 READ COMMITTED dùng khóa, DR03 READ COMMITTED
       khi bật RCSI.
  TH2: NR01 READ COMMITTED, NR02 REPEATABLE READ, NR03 SNAPSHOT.
  TH3: LU01 READ COMMITTED, LU02 REPEATABLE READ, LU03 SERIALIZABLE,
       LU04 SNAPSHOT, LU05 UPDLOCK, LU06 trừ thẳng vào tồn kho,
       LU07 SNAPSHOT kèm thử lại.
  TH4: PR01 REPEATABLE READ, PR02 SERIALIZABLE, PR03 SNAPSHOT.

2. YÊU CẦU MÔI TRƯỜNG, QUYỀN VÀ EDITION
-------------------------------------------------------------------------------
- SQL Server 2019 trở lên, edition Developer hoặc Express đều được. Mức cô lập
  SNAPSHOT và tùy chọn RCSI không đòi hỏi edition Enterprise.
- Công cụ: SSMS, hoặc VS Code với extension MSSQL. Mỗi cửa sổ NV1, NV2 và cửa
  sổ theo dõi khóa phải là một kết nối riêng.
- Quyền khi cài đặt: tạo và xóa CSDL, ALTER DATABASE, tạo thủ tục trong dbo.
  Dùng tài khoản quản trị của SQL Server thử nghiệm là thuận tiện nhất.
- Quyền khi chạy script theo dõi khóa, đo tempdb và xem deadlock: VIEW SERVER
  STATE (SQL Server 2019) hoặc VIEW SERVER PERFORMANCE STATE (SQL Server 2022).
- Nếu dùng SQL Server trong Docker, giờ in ra ở Messages là giờ của máy chủ
  (thường là UTC), lệch 7 tiếng so với giờ Việt Nam.

3. CẤU TRÚC THƯ MỤC
-------------------------------------------------------------------------------
ChuanBi_CSDL_DuLieuNen/
  00_KiemTraMoiTruong.sql     Kiểm tra phiên bản, edition, quyền, CSDL hiện có.
  01_TaoCSDL_VaBang.sql       Tạo 2 CSDL, 3 bảng mỗi CSDL, khóa, ràng buộc,
                              chỉ mục và cấu hình SNAPSHOT/RCSI/ADR.
  02_ThemDuLieu.sql           Tạo dữ liệu mẫu rồi chép sang CSDL thứ hai.
  03_KiemTraSauCaiDat.sql     Kiểm tra cấu hình, số dòng, tồn kho ban đầu,
                              số hóa đơn, doanh thu, chỉ mục và dung lượng.
DirtyRead/                    TH1. Hướng dẫn chi tiết và kết quả: README.md.
  TH1_0_TaoThuTuc.sql         Tạo 2 thủ tục (chạy ở cả 2 CSDL).
  TH1_1_Reset.sql, TH1_2_KiemTra.sql
  DR01..DR03_*_NV1_*.sql, DR01..DR03_*_NV2_*.sql
  test-runs/                  Nhật ký 6 lượt đã chạy.
NonRepeatableRead/            TH2.
  TH2_0_TaoThuTuc.sql, TH2_1_Reset.sql, TH2_2_KiemTra.sql
  NR01_ReadCommitted/, NR02_RepeatableRead/, NR03_Snapshot/
                              Mỗi thư mục có script NV1 và NV2; NR02 có thêm
                              NR02_TheoDoiKhoa.sql.
  NR01_verify/, NR02_verify/, NR03_verify/   Ảnh chụp kết quả đã chạy.
LostUpdate/                   TH3. Hướng dẫn chi tiết: README.md.
  TH3_0_TaoThuTuc.sql, TH3_1_Reset.sql, TH3_2_KiemTra.sql
  TH3_3_XemDeadlock.sql       Lấy đồ thị deadlock từ system_health.
  LU01..LU07_*_NV1_BanHang.sql, LU01..LU07_*_NV2_BanHang.sql
PhantomRead/                  TH4.
  TinhDoanhThuTrongNgay.sql   Tạo thủ tục đếm hóa đơn và tính doanh thu.
  LapHoaDon.sql               Tạo thủ tục lập hóa đơn của NV2.
  Reset.sql, KiemTraCuoi.sql
  PR01..PR03_*_NV1_*.sql, PR01..PR03_*_NV2_*.sql
  test-runs/                  Ảnh chụp (xem mục 9).
ChiPhiTempdb/                 Đo tempdb.
  CP_0_TaoThuTuc.sql          Tạo thủ tục báo cáo SNAPSHOT và cập nhật giá.
  CP_1_DoDungLuong.sql        Đo dung lượng version store.
  CP01_Snapshot/BaoCao.sql, CP01_Snapshot/CapNhat.sql
  test_runs/                  Ảnh chụp 3 lần đo.
utils/
  TheoDoiKhoa.sql             Phiên nào đang chờ, bị phiên nào chặn, khóa gì.
DonDep_XoaCSDL/
  XoaToanBo.sql               Xóa 2 CSDL của đồ án.
TaiLieu/
  QUY_UOC_VIET_SQL.md         Quy ước viết SQL chung của nhóm.

4. CÁCH CÀI ĐẶT
-------------------------------------------------------------------------------
Bước 1. Tạo CSDL và dữ liệu nền. Mở từng file trong ChuanBi_CSDL_DuLieuNen,
chạy TOÀN BỘ từng file theo thứ tự 00 -> 01 -> 02 -> 03 (F5 trong SSMS, không
bôi đen chạy riêng một đoạn). Xem Messages và Results sau mỗi file; nếu có lỗi
thì dừng và xử lý trước khi chạy file tiếp theo. Sau file 03, đối chiếu kết
quả với giá trị mong đợi ghi trong chú thích của file.

CẢNH BÁO: 01_TaoCSDL_VaBang.sql XÓA và tạo lại LongChau_Locking và
LongChau_RCSI nếu chúng đã tồn tại, kể cả các thủ tục đã tạo. 02_ThemDuLieu.sql
xóa dữ liệu cũ trong các bảng để sinh lại dữ liệu nền. Chỉ chạy hai file này
trên môi trường thử nghiệm, và phải tạo lại thủ tục (bước 2) sau khi chạy.

Bước 2. Tạo thủ tục của từng tình huống (mỗi file chạy 1 lần, chạy lại được):
  TH1   : chọn CSDL LongChau_Locking rồi chạy DirtyRead/TH1_0_TaoThuTuc.sql;
          sau đó chọn LongChau_RCSI và chạy lại đúng file đó.
  TH2   : NonRepeatableRead/TH2_0_TaoThuTuc.sql
  TH3   : LostUpdate/TH3_0_TaoThuTuc.sql
  TH4   : PhantomRead/TinhDoanhThuTrongNgay.sql và PhantomRead/LapHoaDon.sql
  tempdb: ChiPhiTempdb/CP_0_TaoThuTuc.sql
Trừ TH1, các file trên tự chọn CSDL LongChau_Locking bằng lệnh USE.

5. CÁCH CHẠY TỪNG KỊCH BẢN
-------------------------------------------------------------------------------
Quy tắc chung cho mọi cấu hình:
  a. Chạy script reset của tình huống (mục 6), xem kết quả đã về ban đầu chưa.
  b. Mở script NV1 và NV2 của cùng một cấu hình ở 2 cửa sổ (2 kết nối) riêng.
  c. Chạy cả file NV1 trước, rồi chạy cả file NV2 trong vòng 5 giây. NV1 chờ
     15 giây ở giữa giao tác để NV2 kịp chen vào.
  d. Chờ cả hai cửa sổ chạy xong, lưu Results và Messages của từng cửa sổ.
  e. Chạy script kiểm tra cuối của tình huống, lưu kết quả, rồi mới reset.
Khi một cửa sổ đang phải chờ, mở cửa sổ thứ ba chạy utils/TheoDoiKhoa.sql để
xem phiên nào chặn phiên nào và loại khóa.

5.1. TH1 Hủy hóa đơn (dirty read) - thư mục DirtyRead
NV1 lập hóa đơn 9100 cho 1 hộp MH0001 (tồn 10 xuống 9), chờ rồi ROLLBACK vì
khách hủy. NV2 tra cứu tồn kho MH0001 trong lúc NV1 đang chờ.
  Cấu hình  CSDL              NV2 đọc được          NV2 có phải chờ
  DR01      LongChau_Locking  9 (số chưa COMMIT)    Không
  DR02      LongChau_Locking  10                    Có, tới khi NV1 ROLLBACK
  DR03      LongChau_RCSI     10                    Không
Reset và kiểm tra cuối: chọn đúng CSDL của cấu hình rồi chạy TH1_1_Reset.sql,
TH1_2_KiemTra.sql. Kiểm tra cuối đúng khi tồn 10, không còn hóa đơn 9100.
Xem đầy đủ các bước và kết quả 6 lượt đã chạy trong DirtyRead/README.md.

5.2. TH2 Nhập bổ sung hàng (non-repeatable read) - thư mục NonRepeatableRead
MH0002 tồn 0. NV1 đọc tồn kho, chờ, đọc lại trong cùng giao tác. NV2 nhập
thêm 10 sản phẩm trong lúc NV1 đang chờ.
  Cấu hình  NV1 đọc lần 1 / lần 2   NV2 có phải chờ
  NR01      0 / 10                  Không
  NR02      0 / 0                   Có, tới khi NV1 COMMIT (khoảng 11 giây)
  NR03      0 / 0                   Không
Kiểm tra cuối (TH2_2_KiemTra.sql): tồn kho 10 ở cả ba cấu hình.
Ở NR02, trong lúc NV2 chờ, chạy NR02_RepeatableRead/NR02_TheoDoiKhoa.sql.

5.3. TH3 Hai nhân viên cùng bán (lost update) - thư mục LostUpdate
MH0003 tồn 10. NV1 bán 2 (hóa đơn 9301), NV2 bán 3 (hóa đơn 9302). Tồn kho
đúng sau cùng phải là 10 trừ tổng số lượng trên các hóa đơn đã lưu được.
  Cấu hình  NV1             NV2                          Tồn cuối  Kiểm tra
  LU01      xem 10, ghi 8   xem 10, ghi 7                7         SAI LỆCH
  LU02      xem 10, ghi 8   xem 10, lỗi 1205             8         ĐÚNG
  LU03      xem 10, ghi 8   xem 10, lỗi 1205             8         ĐÚNG
  LU04      xem 10, ghi 8   xem 10, lỗi 3960             8         ĐÚNG
  LU05      xem 10, ghi 8   chờ, xem 8, ghi 5            5         ĐÚNG
  LU06      xem 10, còn 8   xem 10, trừ 3 còn 5          5         ĐÚNG
  LU07      xem 10, ghi 8   lỗi 3960, thử lại, ghi 5     5         ĐÚNG
Sau LU02 hoặc LU03, chạy TH3_3_XemDeadlock.sql để lấy đồ thị deadlock.
Xem giải thích từng cấu hình trong LostUpdate/README.md.

5.4. TH4 Tổng hợp hóa đơn trong ngày (phantom read) - thư mục PhantomRead
NV1 tổng hợp ngày 20/11/2026 (dữ liệu nền có 43 hóa đơn, 18.444.000 đ): đếm
số hóa đơn và tính doanh thu, chờ, rồi in chi tiết hóa đơn trong cùng giao
tác. NV2 lập hóa đơn 9401 (2 x MH0004 = 24.000 đ) lúc 21:30 ngày 20/11/2026.
  Cấu hình  NV1 đếm được  Danh sách chi tiết         NV2 có phải chờ
  PR01      43 hóa đơn    44 dòng (thêm 9401)        Không
  PR02      43 hóa đơn    43 dòng                    Có, tới khi NV1 COMMIT
  PR03      43 hóa đơn    43 dòng                    Không
Kiểm tra cuối (KiemTraCuoi.sql, chạy TRƯỚC khi reset): 44 hóa đơn,
18.468.000 đ. Sau Reset.sql: tồn MH0004 = 50, ngày 20/11 còn 43 hóa đơn,
không còn hóa đơn thí nghiệm.

5.5. Đo chi phí tempdb - thư mục ChiPhiTempdb
  1. Chạy CP_1_DoDungLuong.sql (đo lần 1, trước thí nghiệm).
  2. Cửa sổ 1 chạy CP01_Snapshot/BaoCao.sql: giao tác SNAPSHOT mở khoảng
     60 giây, đọc tổng giá 2 lần.
  3. Ngay sau đó, cửa sổ 2 chạy CP01_Snapshot/CapNhat.sql: 500 lượt tăng rồi
     giảm giá toàn bộ mặt hàng (giá cuối không đổi).
  4. Khi BaoCao còn đang chạy, chạy lại CP_1_DoDungLuong.sql (đo lần 2).
  5. Khoảng 1 phút sau khi BaoCao xong, chạy lại CP_1_DoDungLuong.sql (lần 3).
Kết quả đã đo: 0 KB, rồi 8.832 KB khi giao tác SNAPSHOT còn mở, rồi 0 KB.
Hai lần đọc của BaoCao đều ra 12.907.000.

6. CÁCH RESET GIỮA CÁC LƯỢT
-------------------------------------------------------------------------------
Chạy script reset TRƯỚC MỖI lượt, khi các cửa sổ của lượt trước đã chạy xong.
  TH1: DirtyRead/TH1_1_Reset.sql (chọn đúng CSDL của cấu hình trước khi chạy)
       MH0001 về tồn 10, xóa hóa đơn 9100..9199.
  TH2: NonRepeatableRead/TH2_1_Reset.sql        MH0002 về tồn 0.
  TH3: LostUpdate/TH3_1_Reset.sql               MH0003 về tồn 10, xóa hóa đơn
                                                9300..9399.
  TH4: PhantomRead/Reset.sql                    Trả lại tồn MH0004, xóa hóa
                                                đơn 9401.
  Đo tempdb: không cần reset, vì giá cuối không đổi.
Mỗi tình huống dùng một mặt hàng và một khoảng mã hóa đơn riêng, nên reset
tình huống này không ảnh hưởng tình huống khác. Nếu script reset chạy mãi
không xong, còn một cửa sổ chưa kết thúc giao tác: sang cửa sổ đó chạy
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION.
Muốn đưa toàn bộ dữ liệu về như lúc mới cài: chạy lại 02_ThemDuLieu.sql.

7. CÁCH DỌN DẸP
-------------------------------------------------------------------------------
Chạy DonDep_XoaCSDL/XoaToanBo.sql để xóa hoàn toàn LongChau_Locking và
LongChau_RCSI, kể cả mọi thủ tục và dữ liệu trong đó. Nên đóng các cửa sổ
NV1, NV2 trước khi chạy. Gói không tạo login, job hay đối tượng nào khác
ngoài hai CSDL này, nên xóa hai CSDL là dọn dẹp xong.

8. DỮ LIỆU VÀ NGUỒN DỮ LIỆU
-------------------------------------------------------------------------------
Hai CSDL có cùng lược đồ và dữ liệu:
  LongChau_Locking : RCSI OFF, ALLOW_SNAPSHOT_ISOLATION ON, ADR OFF.
  LongChau_RCSI    : RCSI ON,  ALLOW_SNAPSHOT_ISOLATION OFF, ADR OFF.
Chỉ TH1 dùng cả hai CSDL (để so READ COMMITTED dùng khóa với RCSI). Các phần
còn lại chạy trên LongChau_Locking.

Mỗi CSDL có 3 bảng: MatHang, HoaDon, ChiTietHoaDon.
  MatHang: 100 dòng; HoaDon: 2.436 dòng; ChiTietHoaDon: 4.872 dòng.
  Hóa đơn từ 01/10/2026 đến 30/11/2026. Ngày 20/11/2026: 43 hóa đơn,
  18.444.000 đ (dùng cho TH4).

Mặt hàng và khoảng mã hóa đơn dành riêng cho từng tình huống:
  TH1: MH0001 tồn 10, hóa đơn 9100..9199.
  TH2: MH0002 tồn 0.
  TH3: MH0003 tồn 10, hóa đơn 9300..9399.
  TH4: MH0004 tồn 50, hóa đơn 9400..9499.

Dữ liệu giả lập: danh mục mặt hàng được soạn với hỗ trợ của AI, không phải dữ
liệu nội bộ thật của FPT Long Châu. Hóa đơn được sinh theo công thức cố định
trong 02_ThemDuLieu.sql nên có thể tạo lại y hệt.

9. TÌNH TRẠNG KIỂM THỬ
-------------------------------------------------------------------------------
  TH1      : đã chạy 6 lượt trên SQL Server 2022 Developer (Linux, Docker),
             nhật ký trong DirtyRead/test-runs.
  TH2      : đã chạy 3 cấu hình trên SSMS, ảnh trong NR01_verify, NR02_verify,
             NR03_verify. Phần lớn ảnh chụp trước khi script được thêm chú
             thích đầu file và trước khi thủ tục có thêm đoạn báo sai mã mặt
             hàng; hai thay đổi này không ảnh hưởng kết quả với MH0002.
  Đo tempdb: đã chạy 1 lượt, ảnh trong ChiPhiTempdb/test_runs.
  TH3      : CHƯA chạy trên SQL Server. Kết quả ở mục 5.3 là dự kiến.
  TH4      : ảnh trong PhantomRead/test-runs chụp bản script cũ, lúc còn tổng
             hợp theo ngày chạy (đếm 0, danh sách 1 dòng). Script hiện tại
             tổng hợp ngày 20/11/2026 nên cần chạy và chụp lại; kết quả ở mục
             5.4 là dự kiến.

Các file SQL lưu ở dạng UTF-8 có BOM, xuống dòng CRLF.
