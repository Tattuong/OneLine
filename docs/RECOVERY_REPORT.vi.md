# Báo cáo khôi phục OneLine

## Tệp đầu vào

- AAB do chủ app cung cấp: `OneLine-release.aab`, SHA-256 `c968d74865e2252ba16fb1da3b042f8501cd1fc1a88be65a91a9b652d42c802c`.
- Năm ảnh `flutter_01.png` đến `flutter_05.png`; một ảnh danh sách IAP.
- Link app: https://play.google.com/store/apps/details?id=com.OneLineMNG.OneLine

AAB gốc được đọc để phân tích, không bị chỉnh sửa. Link Play đã được thử truy cập nhưng không lấy được nội dung trang trong phiên làm việc này; không suy luận tình trạng phát hành từ lỗi tải trang.

## Đọc trực tiếp từ AAB

| Dữ kiện | Kết quả |
| --- | --- |
| Package | `com.OneLineMNG.OneLine` |
| Phiên bản | `1.0.0`, versionCode `1` |
| Android | minSdk 24; compileSdk/targetSdk 36 |
| Framework | Flutter; Dart AOT trong `libapp.so` |
| Kiến trúc | armeabi-v7a, arm64-v8a, x86_64 |
| Font được gọi | PlayfairDisplay, Outfit |
| Sản phẩm | `ol_pack_1` … `ol_pack_10`, `ol_remove_ads` |
| Cấu hình | GET `https://api2.blwsmartware.net/R244.json`, cờ `disable` |
| Lưu trữ | Các chuỗi khóa `ol_entries`, `ol_coins`, `ol_owned_items`, `ol_pin_hash`… |
| Mô hình | Một câu/ngày, một ảnh tùy chọn, màu cảm xúc; không có tài khoản |

AAB còn tên thư viện Dart và symbol native của các lớp như `LineEntry`, `JournalProvider`, `LockProvider`, `ShopProvider`. Những dữ kiện này giúp dựng lại chức năng; chúng không phải các tệp source Dart gốc.

Đã kiểm tra thư mục tại đường dẫn build cũ tìm thấy trong AAB. Nội dung ở đó không khớp OneLine phát hành: giao diện và package đã thay đổi sang dự án khác, các module còn lại không nhất quán. Không sửa thư mục đó. Dự án bàn giao là thư mục mới độc lập. Một snapshot hằng số IAP còn mang ID OneLine cung cấp số sao các gói và thưởng; các giá trị đó vẫn cần đối chiếu cấu hình cửa hàng thật.

## Tài nguyên khôi phục nguyên vẹn

- `assets/recovered/logo.png`
- `assets/recovered/icon_foreground.png`
- Icon Android theo từng mật độ từ `base/res/mipmap-*`.
- Thông báo giấy phép gốc trong `assets/recovered/ORIGINAL_NOTICES.txt`.

Hash tài nguyên nằm trong `aab-inspection.json`. Hai font chữ được tải từ kho Google Fonts chính thức và kèm giấy phép OFL. Ảnh hoàng hôn trong screenshot không nằm trong tài nguyên AAB; ảnh minh họa kết xuất cho kiểm thử được vẽ lại bằng CustomPainter. Ảnh người dùng chọn thật được lưu riêng trên thiết bị.

## Phần được viết lại

Màn Today, Compose, Month, Replay, Shop, Settings, Onboarding, Privacy, App lock; mô hình nhật ký; lớp chuyển đổi SharedPreferences; ví sao và xử lý giao dịch; chọn ảnh, nhắc viết và khóa app. Các phần được viết lại có thể khác cách tổ chức source, chuyển động và chi tiết của bản phát hành.

Các ID theme/background/stroke được giữ theo chuỗi trong AAB. Giá Coral dusk 220 xuất hiện rõ trong ảnh. Các giá khác không đọc được từ ảnh là mặc định dựng lại và được ghi chú tại `lib/models/shop_item.dart`.

Thanh công cụ bàn phím nổi trong ảnh Compose thuộc môi trường bàn phím, không được dựng thành nút giả trong app. Trạng thái mạng/giá tiền trong Shop lấy từ cửa hàng thực; không dùng giá USD hay mua hàng giả.

## Chưa xác minh

- Thanh toán thật và khôi phục quyền mua qua một bản cài từ Play Internal testing.
- Nâng cấp từ bản Play với dữ liệu người dùng thật; chi tiết schema/PIN được suy ra từ dấu vết còn lại và thử bằng fixture, chưa xác nhận trên bản cũ đang chạy.
- PIN/sinh trắc học trên thiết bị thật; cấp quyền chọn ảnh, nhắc viết và lịch nhắc sau khởi động lại.
- iOS; máy hiện tại có Flutter/Android SDK nhưng không có Xcode đầy đủ.
- Mức độ khớp tuyệt đối về mọi giá vật phẩm và hoạt ảnh không có trong ảnh.

Đã thử hai cấu hình giả lập, gồm một máy tạm ở thư mục riêng; cả hai đều bị emulator từ chối do dung lượng trống. Không coi kiểm thử widget là kiểm thử trên thiết bị.

## Tài liệu kỹ thuật

- [Flutter FAQ — Dart AOT](https://docs.flutter.dev/resources/faq)
- [Android App Bundle format](https://developer.android.com/guide/app-bundle/app-bundle-format)
- [in_app_purchase — tác giả Flutter](https://pub.dev/packages/in_app_purchase)
- [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756)

Chi tiết lệnh kiểm tra và kết quả bàn giao nằm trong `VALIDATION.md`.
