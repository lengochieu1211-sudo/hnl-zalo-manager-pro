# HNL Zalo Manager Pro – RC0.9 BUILD GATE FIX 4 (09/12/2026)

## Nguồn đối chiếu
- FULL SOURCE RC0.9 BUILD GATE FIX 3; SHA-256: `bb76bcd6db897183dae1e2f5d9634670950acc9044576a4e8f18114424d3b0a8`.
- Giữ `version: 0.9.0+9`, không đổi schema Drive `HNLv1|`, thư mục `HNL_ZALO_MANAGER`, package Android dự kiến `vn.hnl.hnl_zalo_manager`.
- GitHub repository `lengochieu1211-sudo/hnl-zalo-manager-pro` chưa tìm thấy qua kết nối GitHub: không có exact HEAD/checkpoint remote để đối chiếu. Chỉ sửa bản sao ZIP.

## Lỗi và sửa tối thiểu
1. **Chọn file đè thao tác:** Trước đây `busy` chỉ bật sau picker, bấm liên tiếp có thể mở thao tác trùng. Bây giờ khóa thao tác trước khi mở picker; picker lỗi sẽ đi qua catch/finally.
2. **Sao lưu thiếu file nhưng vẫn báo thành công:** File không có đường dẫn hoặc không tồn tại được đếm và thông báo riêng; không khẳng định file đó đã được sao lưu.
3. **Bản tải lên thiếu kiểm tra nội dung:** Tính MD5 từ file nguồn theo luồng, đối chiếu `size`/`md5Checksum` Drive sau tải. SHA-256 được lưu và kiểm tra lúc khôi phục. Đây là kiểm tra nhất quán dữ liệu, không phải mã hóa và không chống sửa dữ liệu có chủ đích.
4. **Android tự động sao lưu dữ liệu ứng dụng không mã hóa:** đặt `android:allowBackup=false` và `android:fullBackupContent=false` trong manifest Android được tạo; bổ sung kiểm tra idempotence. Không thay đổi sao lưu thủ công lên Google Drive của HNL. Lưu ý kiểm thử thêm các chính sách Android 12+ và nhà sản xuất thiết bị.

## Tệp thay đổi (4)
- `lib/main.dart`
- `scripts/check_source.py`
- `scripts/prepare_android.py`
- `scripts/test_prepare_android.py`

## Bằng chứng kiểm tra
- Static source invariant: 20 / 20 PASS (kiểm tra bằng Python, KHÔNG phải Flutter/Dart compile).
- Test Android Manifest chạy hai lần: PASS.
- Cú pháp Python: PASS; đọc cấu trúc GitHub Actions YAML: PASS.
- ZIP CRC: PASS sau đóng gói, SHA-256 ghi trong tệp checksum.

## GATE CHƯA ĐẠT – KHÔNG ĐƯỢC GỌI CERTIFIED
- Flutter/Android SDK không có trên môi trường, tải SDK qua internet thất bại; Flutter analyze/test/build APK: NOT RUN.
- APK/IPA: NOT BUILT; Google OAuth cần package+SHA1 signing khớp, chưa cấu hình và chưa thử.
- Drive backup/restore từ Android thật và các trường hợp offline/reconnect/switch account: NOT TESTED.
- Lưu dữ liệu trên Drive chưa mã hóa đầu cuối; **không sao lưu nội dung nhạy cảm** đến khi có mã hóa, quản lý khóa và thử khôi phục.
- Sao lưu GitHub/Google Drive: NOT DONE; không tạo/push repo, không thay đổi PROD/hạ tầng.

## Đường tới APK
1. Đưa source trên vào repository HNL Zalo đã được xác minh và có quyền, nhánh DEV (chỉ khi được phép push).
2. Chạy `.github/workflows/flutter-ci.yml` bằng GitHub Actions; lưu lại exact HEAD, run ID, Analyze/Test, SHA-256 `app-debug.apk`.
3. Cấu hình Google Cloud Android OAuth cho `vn.hnl.hnl_zalo_manager` + SHA1 khóa ký thực tế; kiểm tra Drive API và consent.
4. Test Android Runtime Golden: file nhỏ/lớn, ngắt mạng, chuyển tài khoản, điện thoại mới, Drive verify, không mất dữ liệu, xuất file.

> Dữ liệu Zalo nội bộ không thể được đọc hoặc khôi phục trực tiếp bằng các quyền app này. Chỉ file người dùng chủ động chọn/chia sẻ được sao lưu.
