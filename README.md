# OneLine — source Flutter dựng lại

Dự án được viết lại từ AAB `OneLine-release.aab`, ảnh giao diện và các dấu vết còn đọc được. Đây là bản dựng lại để tiếp tục phát triển; tính tương đương hoàn toàn với bản đã phát hành chưa được xác minh trên thiết bị.

## Những phần đã có

- Today: nhật ký theo ngày, một ảnh, màu cảm xúc, thống kê tuần và chuỗi ngày.
- Compose: viết/sửa/xóa, đếm ký tự Unicode, giới hạn 60 hoặc 90 ký tự, chọn ảnh và lưu ảnh vào thư mục của app.
- Lịch tháng; Replay theo năm, điều khiển phát và tốc độ Replay+.
- Ink Shop với Ink, Paper, Stroke, More; vật phẩm, sao hằng ngày và vòng quay.
- Mua sao qua Google Play/App Store, khôi phục Remove ads, lưu mã giao dịch để xử lý callback lặp.
- PIN, sinh trắc học, khóa khi app về nền; nhắc viết lúc 20:00 theo múi giờ thiết bị.
- Giao diện sáng/tối, xuất nhật ký dạng văn bản, trang riêng tư.
- Font Playfair Display và Outfit được đóng gói để không cần tải font khi sử dụng.

## Danh tính app

| Thuộc tính | AAB gốc | Dự án dựng lại |
| --- | --- | --- |
| Android package release | `com.OneLineMNG.OneLine` | `com.OneLineMNG.OneLine` |
| Version | `1.0.0+1` | `1.0.1+2` |
| minSdk / targetSdk | 24 / 36 | 24 / 36 |
| IAP | `ol_pack_1` … `ol_pack_10` | giữ đủ 10 ID |
| Remove ads | `ol_remove_ads` | giữ ID |
| Remote config | `https://api2.blwsmartware.net/R244.json` | chỉ đọc `disable` |

Bản DEBUG dùng package `com.OneLineMNG.OneLine.recovered.preview` và tên **OneLine Preview**. Có thể cài song song với bản Play. Bản preview có kho dữ liệu riêng và không dùng để kiểm thử mua hàng thật của app gốc.

## Chạy và build

Môi trường đã dùng: Flutter 3.44.8 / Dart 3.12.2, Android SDK 36, NDK 28.2.13676358, Android Gradle Plugin 8.11.1. Giữ `pubspec.lock` để dùng cùng phiên bản thư viện đã kiểm tra.

```sh
flutter pub get
flutter run
flutter analyze
flutter test
flutter build apk --debug --target-platform android-arm64 --split-per-abi
flutter build appbundle --release
```

`flutter build appbundle --release` tạo AAB **chưa ký** nếu chưa có `android/key.properties`. Để ký bằng upload key của bạn, tạo file cục bộ theo `android/key.properties.example`. Không có khóa phát hành hay mật khẩu thực nào trong gói source này. Trước lần cập nhật Play, cần đặt versionCode cao hơn tất cả bản đã tải lên Play Console.

## Dữ liệu cũ

Dự án đọc các khóa `ol_entries`, `ol_coins`, `ol_owned_items`, `ol_enabled_items`, giao dịch đã xử lý, cấu hình giao diện và PIN của bản cũ. Trước khi chuyển đổi, tạo bản sao các giá trị gốc trong `ol_original_preferences_backup_v1`. Dữ liệu ứng dụng mới dùng một JSON `ol_recovered_state_v1` để thay đổi nhật ký và ví sao cùng nhau trong một lần ghi. Không xóa các khóa cũ; dữ liệu không đọc được sẽ được giữ lại và báo lỗi thay vì tự tạo nhật ký rỗng.

Các thử nghiệm chuyển đổi hiện dùng dữ liệu giả lập theo cấu trúc đọc được từ AAB. Chưa có thử nghiệm nâng cấp trên một máy đang sử dụng bản Play; khả năng tương thích PIN/ảnh/dữ liệu thực cần được xác nhận trước phát hành.

## Ảnh xem trước

`previews/` chứa ảnh kết xuất từ widget Flutter ở khung 393 × 699 và dùng font thật. Dữ liệu 600 sao, câu mẫu và tranh hoàng hôn chỉ nằm trong bộ kiểm thử. Cài mới không được nạp sẵn nhật ký, tiền hay vật phẩm.

## Nguồn và giới hạn

Xem `docs/RECOVERY_REPORT.vi.md` và `docs/aab-inspection.json`. Logo, icon Android được lấy nguyên từ AAB. Bố cục được đối chiếu với ảnh gửi kèm. Những giá vật phẩm, khoảng thời gian hoạt ảnh hoặc chi tiết không hiện trong ảnh là lựa chọn dựng lại, cần chủ app duyệt nếu muốn khớp tuyệt đối bản cũ.

Mua hàng hiện dùng xử lý trên thiết bị như mô hình app offline; chưa có máy chủ xác minh biên lai. Chưa kiểm thử giao dịch thật qua Play, hủy/hoàn tiền hoặc thiết bị có sinh trắc học. iOS có cấu hình dự án nhưng chưa build do máy hiện tại không có Xcode đầy đủ. Android giả lập không khởi động được vì giới hạn dung lượng trống.
