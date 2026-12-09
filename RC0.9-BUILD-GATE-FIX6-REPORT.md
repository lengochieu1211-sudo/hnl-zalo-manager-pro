# HNL Zalo Manager Pro – RC0.9 Build Gate Fix 6 – Master Report

Ngày: 2026-12-09. Trạng thái: **DEV SOURCE TEST – CHƯA CÓ APK – CHƯA CERTIFIED**.

## Nguồn chuẩn
- Kế thừa ZIP `HNL-Zalo-Manager-Pro-RC0.9-FULL-SOURCE-BUILD-GATE-FIX5.zip` (kiểm tra nội dung trước khi sửa).
- Repository HNL Zalo Public chưa tìm thấy qua GitHub connector; chưa có branch, exact HEAD hay checkpoint GitHub để đối chiếu.
- Giữ `version: 0.9.0+9`, Google Drive root `HNL_ZALO_MANAGER`, metadata hợp lệ `HNLv1|`, metadata pending `HNL_PENDING|`, `drive.file` scope.
- Không push GitHub, không tạo repo, không ghi/xóa Google Drive, không động đến dữ liệu Zalo cá nhân.

## File chỉnh sửa tối thiểu
1. `lib/main.dart`: hạn chế tên file theo **byte UTF-8**, tránh lỗi `FileSystemException` khi tên tiếng Việt/emoji dài và thêm timestamp khi khôi phục. Bảo toàn phần mở rộng PDF, CAD, Excel. Thống kê tổng dung lượng các file hợp lệ đã lập chỉ mục. Khi file trùng có mặt ở nhóm khác, cảnh báo rõ chưa được gán vào nhóm mới, không tự thay đổi metadata đã lưu.
2. `test/safe_file_name_test.dart`: thêm test Dart cho Unicode/emoji và giới hạn byte; **chưa chạy** do thiếu SDK Dart/Flutter.
3. `scripts/check_source.py`: thêm 3 điều kiện kiểm tra tĩnh cho các sửa đổi.

## Kiểm tra đã chạy
- `python scripts/check_source.py`: **23/23 PASS** (tĩnh).
- `python scripts/test_backup_contract.py`: **11/11 PASS** (tĩnh, không thay cho kiểm thử thực tế).
- `python scripts/test_prepare_android.py`: **PASS** (idempotency manifest, 2 lần).
- YAML workflow: **PASS cú pháp/structure**, KHÔNG chạy GitHub Actions.
- Dart lexical token balance: **PASS** (không phải biên dịch Dart).
- Full ZIP + Patch ZIP CRC, SHA-256: **PASS**.

## Gate còn chặn sản phẩm
- Không có `flutter`, `dart`, `sdkmanager`, `adb`, Gradle hoặc Android SDK trong môi trường. Tải Flutter từ `storage.googleapis.com` lỗi DNS (`Could not resolve host`).
- `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk` **chưa chạy**. Không có APK thật.
- GitHub `lengochieu1211-sudo/hnl-zalo-manager-pro` không được tìm thấy. Không có CI run ID hay exact HEAD. GitHub Actions đã viết nhưng chưa thể chạy.
- Cấu hình Google OAuth Android package/SHA-1 và Web Client ID chưa được kiểm chứng. Drive thực tế, khôi phục trên Android và hai thiết bị chưa test.
- File trong Drive chưa mã hóa đầu cuối. KHÔNG sử dụng với dữ liệu nhạy cảm trước khi có mã hóa và runtime test.

## Cách mở khóa build
1. Tạo và kết nối repository GitHub Public theo chủ trương đã chốt (không tự push khi chưa duyệt mã nguồn).
2. Sau khi xác minh exact HEAD, đưa source theo quy trình DEV rồi chạy workflow `HNL Zalo Android APK TEST`; workflow tự chạy Flutter analyze/test/build và xuất artifact APK debug cùng SHA256, SHA1 chứng chỉ ký.
3. Cấu hình Google Cloud OAuth đúng package `vn.hnl.hnl_zalo_manager`, SHA-1 của đúng APK và Web Client ID; chạy thử upload/restore với dữ liệu kiểm thử, mất mạng, đổi tài khoản, nhiều thiết bị.
4. Chỉ khi CI/Build PASS, Runtime Golden PASS, không mất dữ liệu và checkpoint đã lưu Drive mới cấp nhãn CERTIFIED.

## Giới hạn chức năng
HNL hiện chỉ quản lý file do người dùng chọn/chia sẻ hợp lệ. **Không tự chặn Zalo tải media vào cache, không đọc toàn bộ tin nhắn cá nhân, không tự gửi tin cá nhân và không khôi phục lịch sử hội thoại trực tiếp vào Zalo.**
