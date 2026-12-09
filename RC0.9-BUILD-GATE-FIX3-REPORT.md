# HNL Zalo Manager Pro – RC0.9 BUILD GATE FIX 3 – MASTER REPORT
Ngày: 09/12/2026. Không đổi version 0.9.0+9; không có HEAD GitHub xác minh.

## Source cơ sở
- HNL-Zalo-Manager-Pro-RC0.9-FULL-SOURCE-BUILD-GATE-FIX2.zip
- SHA256 nguồn: 029479121f3fbf8f021dbf3953f41ff0f5a1b6a596b3dee1a1924b287917ed94
- So sánh file từ ZIP; không thay đổi dữ liệu người dùng hoặc thư mục Drive.

## Audit và sửa tối thiểu
1. AuthClient không dùng lại access token Google cũ. Mỗi request lấy authHeaders mới từ tài khoản hiện hành (chưa chạy OAuth thật).
2. Dọn `.part` ở mọi nhánh lỗi tải về, ghi đĩa, SHA-256, đổi tên. File hoàn chỉnh chỉ sau kiểm SHA-256.
3. Bổ sung nút **Xuất file đã khôi phục**, sử dụng share_plus 10.1.4; chia sẻ đường dẫn file thay vì đọc toàn bộ video vào RAM. Không đẩy file vào Zalo tự động.
4. Cải thiện tên file xuất đa nền tảng (thay các ký tự cấm trên Windows).
5. `.gitignore` bảo vệ OAuth client configs, signing key, secret, `.env`, file build khỏi repo Public.
6. Bổ sung kiểm tra tĩnh tương ứng và test Dart cho ký tự cấm filename.

## Files changed
- `hnl_zalo_manager/.gitignore`
- `hnl_zalo_manager/README.md`
- `hnl_zalo_manager/lib/main.dart`
- `hnl_zalo_manager/pubspec.yaml`
- `hnl_zalo_manager/scripts/check_source.py`
- `hnl_zalo_manager/test/safe_file_name_test.dart`

## Kiểm tra chứng cứ (tại môi trường hiện tại)
- Python static invariants: PASS (16/16).
- Manifest patch idempotence: PASS (2 lượt).
- Python syntax: PASS.
- YAML workflow parse: PASS.
- ZIP CRC và SHA256: PASS sau đóng gói.

## Không được gọi PASS / CERTIFIED
- Flutter SDK, Android SDK: không được cài / không tải được do DNS ngoài không phân giải.
- Flutter analyze/test/build: NOT RUN; Android APK: NOT BUILT; iOS IPA: NOT BUILT.
- Google OAuth: NOT CONFIGURED; sao lưu/khôi phục Drive thật: NOT TESTED.
- Runtime Android/iOS/Windows, mất mạng, chuyển máy: NOT TESTED.
- Drive backup vẫn chưa mã hóa đầu cuối; KHÔNG dùng với nội dung nhạy cảm.
- GitHub Public `lengochieu1211-sudo/hnl-zalo-manager-pro`: chưa tìm thấy; browser GitHub chưa có phiên đăng nhập được lưu. Không push/deploy/tạo repo.
- Google Drive HNL Zalo backup folder: chưa xác minh tồn tại. Không upload.

## Gate tiếp theo
GitHub Public repo hiện hữu + nguồn đúng HEAD -> CI Flutter analyze/test/build APK debug PASS -> Google Cloud Android OAuth (package `vn.hnl.hnl_zalo_manager`, SHA1 signing) -> cài thử thiết bị -> sao lưu/khôi phục checksum, ngắt mạng -> Golden. CI debug APK không phải sản phẩm đã xác nhận hoạt động với Drive.
