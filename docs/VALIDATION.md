# Kết quả kiểm tra — 26/11/2026

| Kiểm tra | Kết quả |
| --- | --- |
| `flutter analyze` | PASS — No issues found |
| `flutter test --reporter expanded` | PASS — 30 kiểm thử |
| Ảnh golden | PASS — 7 màn hình, font thật; đã xem ảnh kết xuất |
| Màn hình rộng 320 px | PASS — các màn chính không tràn bố cục |
| Nhật ký | PASS — lưu/sửa, giới hạn ký tự Unicode, bảo toàn dữ liệu gốc khi lỗi |
| Chuyển đổi dữ liệu | PASS với fixture khóa cũ; chưa thử nâng cấp từ bản Play trên thiết bị |
| Sao / IAP | PASS với fixture — thưởng đồng thời, callback lặp, mở lại app, bật/tắt quyền mua |
| PIN | PASS với fixture — lưu hash, khóa app, nhập PIN, che cả route đang mở |
| `flutter build apk --debug --target-platform android-arm64 --split-per-abi` | PASS |
| APK | PASS — chỉ ARM64; package preview riêng; chữ ký debug hợp lệ |
| `flutter build appbundle --release` | PASS — build đầy đủ 3 kiến trúc |
| AAB | PASS — package gốc, versionCode 2, minSdk 24 / targetSdk 36; chưa ký |
| Chạy trên Android giả lập | CHƯA THỰC HIỆN — emulator không tạo được phân vùng dữ liệu vì thiếu dung lượng |
| Google Play Billing thật | CHƯA THỬ — cần bản cài qua Play Internal testing và tài khoản thử nghiệm |
| iOS | CHƯA BUILD — không có Xcode đầy đủ |

APK và AAB được tạo từ source bàn giao. `artifact-checks.json` ghi kết quả kiểm tra package, ABI, chứng thư và SHA-256 của APK cuối. `rebuilt-aab-inspection.json` ghi thông tin AAB đã dựng. AAB không chứa chữ ký upload key.

Các ảnh và kiểm thử dùng dữ liệu mẫu riêng. Cài mới bắt đầu với 0 sao và không có nhật ký. Tranh hoàng hôn mẫu không phải ảnh người dùng được lấy lại từ AAB.

Các lần build đầu gặp hết dung lượng. Sau khi dọn các tệp build của chính dự án, APK và AAB đã build thành công. Android giả lập ở lần thử cuối còn khoảng 6,1 GB nhưng cần khoảng 7,4 GB để tạo phân vùng dữ liệu. Vì vậy không khẳng định đã chạy app trên thiết bị hoặc xác nhận chuyển đổi dữ liệu thực.
