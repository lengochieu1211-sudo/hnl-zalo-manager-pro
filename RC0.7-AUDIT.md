# HNL Zalo Manager Pro RC0.7 – Audit / Handoff

Nguồn: RC0.6 ZIP (không có Git exact HEAD); chỉ chỉnh sửa tối thiểu trên bản sao.
- Chặn sao lưu/khôi phục khi chưa kết nối hoặc đang bận.
- Kiểm tra phiên trước/sau kiểm tra toàn vẹn khi khôi phục, xóa file khôi phục nếu phiên thay đổi.
- Không cập nhật trạng thái sao lưu của phiên cũ.
- Bộ lọc nhóm tự trở về 'Tất cả' nếu nhóm đã biến mất sau đồng bộ.
- Nâng version 0.7.0+7.

GIỚI HẠN:
- Chưa có Flutter SDK tại môi trường thực hiện: chưa chạy analyze/test/build.
- Chưa có thư mục Android/iOS native, Google OAuth và SHA-1 signing cấu hình.
- Không có APK/IPA, chưa test Google Drive thật, chưa Runtime Golden.
- Chưa mã hóa nội dung trên Drive; không đưa dữ liệu nhạy cảm lên kho này trước khi có mã hóa.
- Drive file scope chỉ nhìn thấy file do app tạo; không đọc dữ liệu riêng của Zalo.
- Chưa push GitHub hoặc sao lưu Drive.

Bước tiếp: tạo Flutter scaffolding, cấu hình OAuth theo package name thực tế, chạy CI, kiểm thử trên Android.
