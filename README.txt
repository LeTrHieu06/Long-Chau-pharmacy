===============================================================================
 CSC12003 - HỆ QUẢN TRỊ CƠ SỞ DỮ LIỆU - ĐỒ ÁN LÝ THUYẾT
 TOPIC 1: TRANSACTIONS AND CONCURRENCY CONTROL (SQL SERVER)
 Bối cảnh: nhà thuốc thuộc chuỗi FPT Long Châu
 MÔI TRƯỜNG VÀ DỮ LIỆU DÙNG CHUNG
===============================================================================

1. PHẠM VI GÓI
-------------------------------------------------------------------------------
Gói này chỉ chứa phần thiết lập môi trường SQL Server, tạo CSDL, bảng,
khóa chính, khóa ngoại, ràng buộc, chỉ mục, dữ liệu mẫu, kiểm tra sau cài đặt
và dọn dẹp. Kèm theo là quy ước viết SQL và dữ liệu dùng chung của nhóm.

Theo phân công mới, TH1 (Dirty Read) do Nguyễn Hữu Nhật Minh phụ trách.
Toàn bộ script và hướng dẫn thực nghiệm TH1 đã được tách khỏi gói này.
TH3 (Lost Update) do Nguyên phụ trách, nằm trong thư mục LostUpdate; cách chạy
và kết quả dự kiến ghi trong LostUpdate/README.md (chưa chạy trên SQL Server).
Các phần TH1, TH2, TH4 và theo dõi khóa do từng thành viên đưa vào các thư mục
DirtyRead, NonRepeatableRead, PhantomRead và utils; phần đo tempdb chưa có.

2. YÊU CẦU MÔI TRƯỜNG
-------------------------------------------------------------------------------
- SQL Server 2019 hoặc 2022, Developer hoặc Express (dùng cho học tập).
- SSMS trên Windows, hoặc công cụ MSSQL tương thích để kiểm thử trên macOS.
- Quyền tạo CSDL và thay đổi cấu hình, quyền xem DMV phục vụ kiểm tra.
  Dùng tài khoản quản trị của SQL Server thử nghiệm để thiết lập thuận tiện.
- Nếu dùng SQL Server trong Docker trên Mac, cần khởi động container và
  kết nối thành công trước khi chạy các file bên dưới.

3. CẤU TRÚC THƯ MỤC
-------------------------------------------------------------------------------
ChuanBi_CSDL_DuLieuNen/
  00_KiemTraMoiTruong.sql     Kiểm tra phiên bản, edition, quyền và CSDL hiện có.
  01_TaoCSDL_VaBang.sql       Tạo 2 CSDL, 3 bảng mỗi CSDL, khóa, ràng buộc,
                              chỉ mục và cấu hình SNAPSHOT/RCSI/ADR.
  02_ThemDuLieu.sql          Tạo dữ liệu mẫu rồi chép sang CSDL thứ hai.
  03_KiemTraSauCaiDat.sql     Kiểm tra cấu hình, số dòng, tồn kho ban đầu,
                              số hóa đơn, doanh thu, chỉ mục và dung lượng.
DonDep_XoaCSDL/
  XoaToanBo.sql              Xóa 2 CSDL của đồ án (chỉ chạy khi thật sự cần).
TaiLieu/
  QUY_UOC_VIET_SQL.md         Quy ước để các thành viên viết code thống nhất.
LostUpdate/                   TH3 Hai nhân viên cùng bán (Nguyên).
  TH3_0_TaoThuTuc.sql         Tạo 3 thủ tục bán hàng trong LongChau_Locking.
  TH3_1_Reset.sql             MH0003 về tồn 10, xóa hóa đơn 9300..9399.
  TH3_2_KiemTra.sql           Kiểm tra cuối: ĐÚNG hoặc SAI LỆCH.
  TH3_3_XemDeadlock.sql       Lấy đồ thị deadlock từ system_health.
  LU01..LU07_*_NV1/NV2_*.sql  7 cặp script cho 2 cửa sổ NV1 và NV2.
DirtyRead/, NonRepeatableRead/, PhantomRead/, utils/
                              TH1 (Nhật Minh), TH2 (Hiếu), TH4 và theo dõi khóa (Ngạn).
.gitattributes, .gitignore    Cấu hình Git dùng chung.

4. CÁCH CÀI ĐẶT VÀ KIỂM TRA
-------------------------------------------------------------------------------
Giải nén gói, mở từng file trong ChuanBi_CSDL_DuLieuNen, kết nối tới SQL Server và chạy
toàn bộ từng file theo thứ tự 00 -> 01 -> 02 -> 03. Dùng F5 trong SSMS
hoặc lệnh MS SQL: Execute Query trong VS Code (không chọn riêng một đoạn).
Kiểm tra Messages/Results sau mỗi file; nếu có lỗi, dừng và xử lý trước
khi chạy file tiếp theo.

CẢNH BÁO: 01_TaoCSDL_VaBang.sql XÓA và tạo lại LongChau_Locking và
LongChau_RCSI nếu chúng đã tồn tại, kể cả các thủ tục đã tạo. Chỉ chạy
trên môi trường thử nghiệm riêng sau khi xác nhận không cần giữ dữ liệu cũ.
02_ThemDuLieu.sql xóa dữ liệu cũ trong các bảng để sinh lại dữ liệu nền.
Không chạy lại hai file này khi các thành viên đang thực nghiệm.

Sau khi file 03 chạy xong, đối chiếu với giá trị mong đợi trong chú thích
của file. Gói này không cần chạy thêm thủ tục TH1 hay bất kỳ tình huống nào
để hoàn tất bước khởi tạo CSDL và dữ liệu dùng chung.

5. THIẾT KẾ VÀ DỮ LIỆU CHUNG
-------------------------------------------------------------------------------
Hai CSDL có cùng lược đồ và dữ liệu:
  LongChau_Locking : RCSI OFF, ALLOW_SNAPSHOT_ISOLATION ON, ADR OFF.
  LongChau_RCSI    : RCSI ON,  ALLOW_SNAPSHOT_ISOLATION OFF, ADR OFF.

Mỗi CSDL có 3 bảng: MatHang, HoaDon, ChiTietHoaDon.
Số dòng mong đợi theo script sinh dữ liệu:
  MatHang: 100; HoaDon: 2.436; ChiTietHoaDon: 4.872.
  Ngày 20/11/2026: 43 hóa đơn; ngày 21/11/2026: 39 hóa đơn.

Giữ nguyên dữ liệu nền dành riêng cho từng tình huống:
  MH0001: tồn 10 (TH1 - Nhật Minh).
  MH0002: tồn 0  (TH2 - Hiếu).
  MH0003: tồn 10 (TH3 - Nguyên).
  MH0004: tồn 50 (TH4 - Ngạn).
Mã hóa đơn từ 9000 trở lên dành cho thực nghiệm; các khoảng mã được nêu
trong tài liệu quy ước. Không xóa mặt hàng MH0001 hoặc CSDL LongChau_RCSI
vì Nhật Minh vẫn cần chúng để xây dựng TH1.

Dữ liệu giả lập: danh mục mặt hàng được soạn với hỗ trợ của AI, không phải
dữ liệu nội bộ thật của FPT Long Châu. Hóa đơn được sinh theo công thức cố
định để có thể tái tạo. Các con số nêu trên là giá trị mong đợi, cần chạy
file kiểm tra để xác nhận trên SQL Server thực tế.

6. TÍCH HỢP VÀ DỌN DẸP
-------------------------------------------------------------------------------
Sau khi cài đặt, chia sẻ phần môi trường và dữ liệu chung cho cả nhóm.
Mỗi thành viên tự bổ sung thủ tục, script chạy, reset và kiểm tra của
tình huống được giao theo TaiLieu/QUY_UOC_VIET_SQL.md.
Không tự đổi schema, tên cột, mã mặt hàng hoặc cấu hình CSDL.

Chỉ chạy DonDep_XoaCSDL/XoaToanBo.sql khi muốn xóa hoàn toàn cả hai CSDL.
Lệnh này làm mất toàn bộ dữ liệu và thủ tục trong hai CSDL của đồ án.

Các file SQL được giữ nguyên từ gói nguồn, lưu UTF-8 có BOM.
Bản ZIP đã tách TH1; chưa thực hiện kiểm thử lại trên SQL Server.
