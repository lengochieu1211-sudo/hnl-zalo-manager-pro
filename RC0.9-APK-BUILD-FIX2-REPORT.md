# MASTER REPORT — HNL Zalo RC0.9 APK Build Gate Fix 2

Ngày: 2026-12-09. Source cơ sở: `HNL-Zalo-Manager-Pro-RC0.9-FULL-SOURCE-BUILD-PREP.zip`, SHA-256 `5de8ae93b017499aabd87d94a21b66432037502674b7f5e8deee1db1ee32ee22` (đối chiếu tại runtime).

GitHub: chưa xác định repo HNL Zalo/branch/exact HEAD; không push/merge/deploy.

## Audit vấn đề & xử lý tối thiểu
1. Test filename dùng biểu thức `String * int` không tương thích Dart; thay bằng `List.filled(...).join()`. Không thay đổi logic sanitization cũ.
2. Source trước đó không có `analysis_options.yaml` trong khi Flutter scaffold có thể tạo cấu hình phụ thuộc `flutter_lints` chưa khai báo; bổ sung cấu hình analyzer tự chứa.
3. Giao diện `Column` với nhiều điều khiển cố định + `Expanded` dễ tràn khi màn hình nhỏ/bàn phím bật; thay outer container thành `SafeArea + ListView`, giữ danh sách kết quả trong khung 320 px.
4. Nhãn nhóm/công trình có thể quá dài khi ghi Drive metadata; chuẩn hóa tối đa 120 ký tự, không thay đổi schema `HNLv1|` hoặc folder Drive.
5. Source invariant script còn kiểm version `0.8.0+8` trong RC0.9; sửa kiểm đúng `0.9.0+9` và bổ sung điều kiện UI, cảnh báo dữ liệu nhạy cảm.
6. CI và script Windows bổ sung chạy kiểm tra invariant và kiểm tra idempotent manifest trước các bước Flutter.
7. Bổ sung cảnh báo nội dung sao lưu chưa mã hóa đầu cuối trên giao diện, tài liệu và report.

## Bằng chứng kiểm thử trên môi trường hiện tại
- `python3 scripts/check_source.py`: **12/12 PASS** (kiểm tra tĩnh biểu thức, không chứng minh runtime).
- `python3 scripts/test_prepare_android.py`: **PASS** (manifest patch idempotent trong 2 lần chạy).
- `python3 -m py_compile scripts/*.py`: **PASS**.
- Parse `.github/workflows/flutter-ci.yml` và `analysis_options.yaml`: **PASS**.
- Kiểm tra ZIP CRC + SHA-256: kiểm tra khi đóng gói.

## Chưa đạt, không được gọi CERTIFIED
- Flutter analyze/test/build và Android SDK: **NOT RUN** (không có flutter/dart/Android SDK tại môi trường, máy chủ download Flutter không phân giải DNS).
- Android APK/IPA: **NOT BUILT**; OAuth/Drive thật, ảnh/video/file lớn, nhiều thiết bị, mất mạng, Runtime Golden: **NOT TESTED**.
- Đồng bộ Drive và khôi phục từ Drive chưa kiểm thử. Backup Drive hiện chưa mã hóa. Không lưu thông tin bí mật vào repo Public.
- Source RC0.9 vẫn chưa có repo HEAD được chứng thực; không có bản backup Drive của lần sửa này.

## Ghi chú bàn giao
Đây là bản sửa **BUILD GATE**, không đổi version, Drive folder, metadata schema, project ID hay quyền truy cập. Không tự xóa/di chuyển/khôi phục dữ liệu cũ. Chỉ phát hành APK khi CI thực sự PASS và cấu hình Google OAuth đúng.
