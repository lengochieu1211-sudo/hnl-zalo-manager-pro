# Google OAuth / Google Drive — HNL Zalo Manager Pro

**Trạng thái:** CHƯA kết nối Google Cloud thật. Không có Google API key, credential hay dữ liệu người dùng trong source.

## Để APK có thể đăng nhập Drive

1. Trong Google Cloud Console, chọn project của riêng HNL Zalo (không dùng chung hoặc thay đổi Firebase HNL QLTC). Bật **Google Drive API** và cấu hình **OAuth consent screen** với scope `https://www.googleapis.com/auth/drive.file`. Nếu ở chế độ Testing, cấp quyền test user; lưu ý giới hạn/tuổi thọ token của Google.
2. Tạo **OAuth Client ID – Android**, package chính xác `vn.hnl.hnl_zalo_manager`, thêm SHA-1 từ **CHÍNH keystore ký APK đang cài**.
3. Tạo **OAuth Client ID – Web application** thuộc cùng project. Gán giá trị ID (KHÔNG phải client secret) vào biến build `HNL_GOOGLE_WEB_CLIENT_ID`.
4. Build Windows: đặt `$env:HNL_GOOGLE_WEB_CLIENT_ID='...apps.googleusercontent.com'` rồi chạy `scripts/BUILD-ANDROID-WINDOWS.ps1`.
5. Build GitHub Actions: đặt repository variable `HNL_GOOGLE_WEB_CLIENT_ID` (không phải secret); workflow dùng `--dart-define`. Artifact xuất `DEBUG-SIGNING-FINGERPRINTS.txt`.
6. **Quan trọng:** Build debug trên runner GitHub thường tạo keystore mới mỗi lần, SHA-1 có thể khác. APK phát hành thật cần keystore cố định được bảo vệ ngoài GitHub Public, đăng ký SHA-1 của khóa đó và đối chiếu chữ ký APK. Không tự tạo/thay khóa phát hành đã tồn tại.
7. Kiểm tra thật: sign-in, file nhỏ/lớn, mất mạng, chọn lại tài khoản, backup và restore từ điện thoại thứ hai. Chỉ khi PASS mới công nhận Runtime Golden.

## Tại sao không nhúng google-services.json?

Mã ứng dụng dùng `serverClientId` truyền lúc khởi tạo `google_sign_in 6.x`, tránh phụ thuộc Firebase hoặc google-services.json. Chưa cấu hình Web Client ID thì APK chỉ hiển thị giao diện và không cho bấm kết nối Drive; đó là chủ đích để không đánh lừa về trạng thái đăng nhập.

## Giới hạn không thể bỏ qua

- Scope `drive.file` chỉ truy cập file do ứng dụng tạo hoặc được người dùng cho phép; không đọc CSDL nội bộ Zalo.
- Sao lưu file chưa mã hóa đầu cuối; không dùng cho dữ liệu nhạy cảm.
- Đây không phải hướng dẫn bypass Zalo hay OAuth. Không commit client secret, access token, signing keystore, credentials hoặc dữ liệu riêng lên GitHub Public.
