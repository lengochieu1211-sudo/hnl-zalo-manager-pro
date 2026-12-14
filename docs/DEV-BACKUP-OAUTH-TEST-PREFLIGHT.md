# TEST6 R3 • Google Cloud riêng
Chỉ dùng HNL Zalo Manager Pro. Tìm theo tên và ID hnl-zalo-manager-pro bằng tài khoản chính trước khi tạo. Nếu tên trùng hoặc ID thuộc tài khoản khác, dừng để xác minh. Không dùng QLTC. Không liên kết thanh toán hay Firebase.
1. Bật Google Drive API. Google Auth Platform → Branding, Audience External / Testing, thêm email thử. Data Access chỉ yêu cầu quyền Drive https://www.googleapis.com/auth/drive.file.
2. Windows có JDK, từ thư mục source chạy .\scripts\TEST6-Key.ps1 để đọc khóa. Nếu chưa từng có khóa TEST riêng, chạy lại với -Create. Giữ khóa trong %LOCALAPPDATA%\HNL-Zalo-Private và sao lưu riêng có mã hóa. Khóa debug chỉ để thử. Không gửi khóa qua chat.
3. Clients → Android với vn.hnl.hnl_zalo_manager và SHA-1 vừa đọc. Tạo Web application riêng cho serverClientId, không đưa client secret vào ứng dụng.
4. Repo lengochieu1211-sudo/hnl-zalo-manager-pro → Settings → Secrets and variables → Actions. Variables gồm HNL_ZALO_PROJECT_NUMBER (số project đã xác nhận), HNL_GOOGLE_WEB_CLIENT_ID, HNL_ZALO_TEST_ANDROID_SHA1, HNL_ZALO_OAUTH_TEST_ENABLED=true. CI so khớp tiền tố số theo định dạng dự kiến, không xác minh quyền sở hữu hoặc loại client. Nếu định dạng khác, kiểm tra Console trước khi sửa.
5. Nếu chưa có secret và đã xác nhận đúng repo, dùng PowerShell với GitHub CLI đã đăng nhập để lưu trực tiếp, không in nội dung khóa.
```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:LOCALAPPDATA\HNL-Zalo-Private\hnl-zalo-test.keystore")) | gh secret set HNL_ZALO_TEST_DEBUG_KEYSTORE_B64 --repo lengochieu1211-sudo/hnl-zalo-manager-pro
```
6. Sau khi được phép push dev, kiểm tra Actions tại đúng commit, package, SHA-1 và SHA256 APK. Cài trên thiết bị thử riêng. Giữ nguyên dữ liệu bản cũ nếu khác chữ ký. Thử ảnh và PDF không nhạy cảm, đối chiếu SHA256 trước và sau khôi phục, kiểm tra trùng, mất mạng, kết nối lại, đổi tài khoản và thiết bị thứ hai. Không xóa bản gốc. Không mặc định có quyền đọc Zalo nội bộ.
