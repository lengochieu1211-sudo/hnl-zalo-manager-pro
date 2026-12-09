# HNL Zalo Manager Pro — RC0.9 Build Gate Fix 2

**Trạng thái: SOURCE/CI CANDIDATE, CHƯA CÓ APK.** Bộ source này duy trì phiên bản `0.9.0+9` để tránh đánh tráo trạng thái. 

## Có trong mã nguyên mẫu
- Google Drive `drive.file` (chỉ file do ứng dụng tạo/cấp quyền), thư mục `HNL_ZALO_MANAGER`.
- Chọn file thủ công từ Android, kiểm SHA-256, truyền luồng lên Drive, tái tạo danh sách từ metadata, lọc theo nhóm/công trình.
- Khôi phục về thư mục riêng của ứng dụng, xác minh SHA-256 trước khi công nhận file hoàn chỉnh.
- Cảnh báo chưa mã hóa đầu cuối; không có khả năng đọc tin nhắn/chat riêng trong Zalo.

## Bước build APK TEST (cần Flutter SDK + Android SDK)
Windows 11: Chạy PowerShell tại root dự án:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/BUILD-ANDROID-WINDOWS.ps1
```

Linux/GitHub Actions: Chạy workflow `.github/workflows/flutter-ci.yml` trên repo dự án và nhánh DEV sau khi xác minh đúng HEAD. CI tạo cấu trúc Android bằng `flutter create` và chạy analyze/test/build debug. File dự kiến `build/app/outputs/flutter-apk/app-debug.apk` **chỉ tồn tại sau khi workflow chạy PASS**.

Mã gói Android kỳ vọng: `vn.hnl.hnl_zalo_manager` (tạo bởi `flutter create --org=vn.hnl`). Để Google Drive đăng nhập thật, cần đăng ký Android OAuth client trên Google Cloud với **đúng** package ID, chứng chỉ ký SHA-1 và bật Drive API. Chứng chỉ debug trên GitHub có thể khác chứng chỉ debug trên máy Windows. Không đưa client secret, token hoặc signing key vào repository Public.

## Giới hạn và bảo mật
- **Không mã hóa đầu cuối nội dung hay metadata trên Drive**. Không sao lưu dữ liệu nhạy cảm trước khi hoàn thiện và kiểm tra mã hóa.
- Không tự đọc CSDL Zalo, không chặn tải media bên trong Zalo, không tự gửi tin cá nhân, không ghi đè tin nhắn Zalo khi khôi phục.
- Tài liệu vẫn trong source; chưa có Firebase, Android APK/iOS IPA, runtime Golden, CI thật, hoặc chứng nhận CERTIFIED.
- Chưa có sao lưu trên Drive nguồn và chưa xác minh repo/exact HEAD.

Xem `BUILD-CHECKLIST.md` và `RC0.9-APK-BUILD-FIX2-REPORT.md`.

## Bổ sung Build Gate Fix 3 – Không đổi schema
- `AuthClient` lấy lại `authHeaders` trước mỗi yêu cầu Drive; tránh dùng mã truy cập Google đã hết hạn trong phiên dài.
- Khôi phục `.part`: dọn file tải dở sau mọi lỗi đọc, ghi, kiểm SHA-256 hoặc đổi tên; chỉ đổi `.part` thành file hoàn chỉnh sau khi xác minh SHA-256.
- Nút **Xuất file đã khôi phục** mở bảng chia sẻ hệ điều hành (share_plus 10.1.4), để lưu file ra ngoài kho HNL. File lớn được chia sẻ bằng đường dẫn, không đọc toàn bộ vào bộ nhớ.
- Thêm `.gitignore` loại trừ khoá ký, token, cấu hình máy, file Google OAuth/Service Account khỏi GitHub Public.
- Đây vẫn là source candidate; chưa có chứng cứ chạy Flutter/Android thật, OAuth chưa được cấu hình và file sao lưu trên Drive **chưa mã hóa**.


## Build Gate Fix 5 — tiếp tục 09/12/2026

- **Hai pha khi tải lên Drive**: file mới có metadata `HNL_PENDING|...`, chỉ chuyển thành `HNLv1|...` sau kiểm tra kích thước và MD5 phía Drive, SHA-256 của nguồn; file pending không tính là sao lưu thành công. Giữ nguyên schema bản sao lưu **đã xác minh** `HNLv1|...`; không tự xóa dữ liệu.
- **OAuth Android**: cần `HNL_GOOGLE_WEB_CLIENT_ID` khi build. Không có thì APK demo không cho kết nối Drive; tránh báo sai tình trạng. Xem `docs/GOOGLE-OAUTH-SETUP.md`.
- **CI** xuất SHA-256 APK, commit/run ID, SHA1/SHA256 debug signing keystore. SHA1 trên mỗi runner GitHub có thể thay đổi; chưa thể xác nhận OAuth nếu chưa đăng ký đúng SHA1 của APK.
- Bổ sung test contract tĩnh và thống kê bản tải lên chờ kiểm tra trên Drive.
- Chưa có Flutter SDK/Android SDK để thực thi `flutter analyze`, `flutter test`, `flutter build apk` và Runtime Golden.
