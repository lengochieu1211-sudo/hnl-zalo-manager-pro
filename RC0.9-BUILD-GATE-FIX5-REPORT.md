# HNL Zalo Manager Pro — RC0.9 Build Gate Fix 5
Ngày 09/12/2026 — DEV SOURCE TEST, CHƯA CERTIFIED

## Nguồn kiểm tra
- Kế thừa đúng `HNL-Zalo-Manager-Pro-RC0.9-FULL-SOURCE-BUILD-GATE-FIX4.zip`.
- Không có GitHub exact HEAD, không có repo `lengochieu1211-sudo/hnl-zalo-manager-pro` tìm thấy bằng kết nối hiện tại; KHÔNG đẩy GitHub hay đổi hạ tầng.
- Giữ `version: 0.9.0+9`, ID dự kiến `vn.hnl.hnl_zalo_manager`, Drive `HNL_ZALO_MANAGER`, schema bản hoàn chỉnh `HNLv1|`.

## Audit và sửa tối thiểu
1. **Nguy cơ mất tính toàn vẹn:** file được đánh dấu `HNLv1|` trước khi server kiểm tra nội dung. Khi upload gián đoạn, lần đồng bộ tiếp theo có thể coi file lỗi là bản đã sao lưu. FIX: metadata `HNL_PENDING|`, kiểm MD5/kích thước, đọc lại SHA-256 từ nguồn, xác minh phiên đăng nhập và chỉ sau đó cập nhật metadata `HNLv1|`. Không xóa file gốc hoặc file pending.
2. **Không phân biệt bản chưa xác minh:** đồng bộ đếm và cảnh báo số file pending; không nhận chúng là bản sao lưu hợp lệ, không tự xóa trên Google Drive.
3. **Google OAuth chưa cấu hình:** bổ sung `--dart-define=HNL_GOOGLE_WEB_CLIENT_ID=...` và `GoogleSignIn(serverClientId: ...)` (google_sign_in 6.x), cảnh báo rõ khi chưa cấu hình. KHÔNG đưa Web Client Secret hoặc token lên repo.
4. **Không có bằng chứng chứng chỉ ký APK:** quy trình CI ghi SHA1/SHA256 của debug keystore và metadata build; tài liệu nêu rõ keystore GitHub Actions có thể khác giữa các lần build.
5. **Gate kiểm tra**: script `test_backup_contract.py` kiểm tra thứ tự xác minh trước khi cập nhật catalog. Đây là tĩnh, KHÔNG phải test thực tế.

## Kiểm thử chạy thật tại môi trường chỉnh sửa
- `python3 scripts/check_source.py`: 20/20 PASS (invariant tĩnh).
- `python3 scripts/test_backup_contract.py`: 11/11 PASS (contract tĩnh).
- `python3 scripts/test_prepare_android.py`: PASS (manifest chạy 2 lần không trùng quyền).
- Python compileall: PASS.
- GitHub Actions YAML parser: PASS.
- SHA-256 và ZIP CRC: PASS sau đóng gói.

## GATE CHƯA ĐẠT
- Flutter SDK và Android SDK không có; không có truy cập tải SDK từ môi trường. `flutter analyze/test/build` NOT RUN.
- GitHub repository HNL Zalo chưa được xác minh; Actions NOT RUN, exact HEAD/CI run ID NOT AVAILABLE.
- Android APK/iOS IPA NOT BUILT.
- Google Cloud OAuth Android package + SHA1 + Web client ID chưa có; Google Drive kết nối thật NOT TESTED.
- Runtime Golden Android/iOS/Windows (mất mạng, 2 thiết bị, sao lưu/khôi phục, bảo mật) NOT TESTED.
- Sao lưu không mã hóa đầu cuối; không dùng với dữ liệu nhạy cảm cho đến khi có mã hóa đã test.

## Rủi ro còn lại
- Bản tải lên `HNL_PENDING|` chưa được làm sạch tự động để tránh xóa nhầm; có thể tốn dung lượng trên Drive, cần chức năng rà soát và lựa chọn thủ công sau.
- SHA/MD5 kiểm tra nội dung trong luồng xử lý nhưng chưa có cơ sở đảm bảo mạnh về tính bất biến nếu file bị thay đổi đồng thời; cần test file lớn, cạnh tranh nhiều thiết bị.
- Vẫn chưa mã hóa metadata, dữ liệu trên Drive. Không có quyền đọc dữ liệu Zalo riêng tư và không thể khôi phục tin nhắn trực tiếp vào Zalo.

## Các bước để đến APK
1. Dùng FULL SOURCE này trên `dev` sau khi có repository đã xác minh và được cho phép push; hiện KHÔNG push.
2. Với Flutter+Android SDK đã cài, chạy `scripts/BUILD-ANDROID-WINDOWS.ps1` hoặc workflow `.github/workflows/flutter-ci.yml` trên GitHub.
3. Thiết lập OAuth tại `docs/GOOGLE-OAUTH-SETUP.md`, kiểm SHA1 của khóa ký APK thật, **không** ghi secret vào Public.
4. Đối chiếu Analyze/Test/Build, ký APK, cài Android; thử sao lưu/khôi phục, mất mạng, đổi tài khoản, 2 thiết bị.
5. Backup FULL SOURCE/PATCH/REPORT lên Google Drive HNL riêng, xác minh checksum và chỉ sau đó cấp CERTIFIED.
