# Cẩm nang chăm vợ yêu

Ứng dụng Flutter tiếng Việt để lưu ghi chú, lịch nhắc và kế hoạch đi chơi. Dữ liệu riêng tư được lưu cục bộ trên thiết bị; ứng dụng không có tài khoản và không đồng bộ dữ liệu cá nhân lên máy chủ.

- Phiên bản Android hiện tại trong `pubspec.yaml`: `1.0.6+7`.
- Bản Android GitHub Release mới nhất hiện tại: [v1.0.6](https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/latest).
- Trang tải Android và dùng ứng dụng trên iPhone: [GitHub Pages](https://tamduong10112005-svg.github.io/cam-nang-cham-vo-yeu/).
- Ứng dụng chưa được phát hành trên Google Play hoặc App Store.

## Cài đặt trên thiết bị

### Android

- Mở [trang tải ứng dụng](https://tamduong10112005-svg.github.io/cam-nang-cham-vo-yeu/) trên điện thoại Android.
- Chạm **Tải ứng dụng Android**, mở tệp APK vừa tải và xác nhận cài đặt.
- Android có thể yêu cầu cho phép cài ứng dụng từ trình duyệt hoặc ứng dụng quản lý tệp.

### iPhone

- Mở [trang tải ứng dụng](https://tamduong10112005-svg.github.io/cam-nang-cham-vo-yeu/) bằng Safari.
- Chạm **Mở ứng dụng trên iPhone** để mở bản web.
- Trong Safari, chạm **Chia sẻ**, chọn **Thêm vào Màn hình chính**, bật **Mở dưới dạng ứng dụng web** nếu tùy chọn xuất hiện, rồi chạm **Thêm**.
- iOS yêu cầu người dùng tự xác nhận thao tác thêm biểu tượng; trang web không thể tự thêm ứng dụng.
- Đây là PWA chạy bằng trình duyệt, không phải ứng dụng iOS từ App Store.

## Chức năng

- **Trang chủ:** lời chào cá nhân, ngày hiện tại, thông tin chu kỳ dự đoán, việc hôm nay và kỷ niệm sắp tới.
- **Sổ tay:** tạo, sửa, xóa, tìm kiếm và yêu thích ghi chú; phân loại món ăn, địa điểm, sở thích và nhật ký; lưu ảnh cùng ghi chú.
- **Địa điểm:** lưu tên, địa chỉ và đường dẫn riêng. Nút mở bản đồ ưu tiên đường dẫn; nếu không có đường dẫn thì tìm bằng địa chỉ, không ghép tên địa điểm vào truy vấn.
- **Chu kỳ:** lưu ngày bắt đầu, độ dài chu kỳ, lịch sử, triệu chứng, tâm trạng và mức đau. Dự đoán chỉ để tham khảo, không chẩn đoán và không dùng để tránh thai.
- **Lịch nhắc:** tạo kỷ niệm, việc chăm sóc và lịch sức khỏe; lịch có thể lặp hằng ngày, hằng tuần, hằng tháng hoặc hằng năm.
- **Thông báo:** bật/tắt các nhóm mùa, chu kỳ, kỷ niệm, sức khỏe và việc chăm sóc; đặt giờ nhắc chung. Kỷ niệm hằng năm được nhắc trước 30, 7, 3, 1 ngày và đúng ngày.
- **Lịch đi chơi:** tạo nhiều kế hoạch; mỗi kế hoạch có các khung giờ, địa điểm, ghi chú, địa chỉ hoặc link bản đồ, ảnh và chi phí dự kiến; ứng dụng tính tổng chi phí.
- **Chia sẻ lịch đi chơi:** gửi nội dung lịch trình và chi phí qua chức năng chia sẻ của thiết bị. Người nhận xem được nội dung đã gửi; đây không phải lịch đồng bộ trực tuyến.
- **Hồ sơ:** biệt danh, màu giao diện, mã PIN, sinh trắc học trên Android nếu thiết bị hỗ trợ, sao lưu và khôi phục dữ liệu.
- **Bản cập nhật Android:** ứng dụng kiểm tra GitHub Releases khi mở và có mục kiểm tra thủ công trong **Hồ sơ → Cập nhật ứng dụng**.

## Lưu trữ và quyền riêng tư

- Android và bản PWA trên iPhone lưu dữ liệu riêng trên từng thiết bị; dữ liệu không tự chuyển hoặc đồng bộ giữa hai bản.
- Ghi chú, lịch, kế hoạch đi chơi, chu kỳ và một số cài đặt riêng tư được mã hóa AES-GCM trong kho dữ liệu của ứng dụng; mã PIN được băm bằng PBKDF2.
- Trên Android, ảnh đính kèm được lưu trong thư mục riêng của ứng dụng. Ảnh không được mã hóa riêng từng tệp.
- Tệp sao lưu JSON chứa dữ liệu cá nhân và ảnh nhưng không được mã hóa. Chỉ lưu hoặc gửi tệp này qua nơi bạn tin cậy.
- Chức năng cập nhật Android chỉ gửi yêu cầu đọc thông tin release công khai trên GitHub và tải APK; nội dung ghi chú, lịch và chu kỳ không được gửi lên GitHub.
- Xóa dữ liệu ứng dụng hoặc xóa dữ liệu trang web khỏi trình duyệt có thể làm mất dữ liệu chưa sao lưu.

## Khác biệt giữa Android và PWA

- Android có thể lên lịch thông báo hệ thống; Android có thể giao thông báo trễ khi tiết kiệm pin hoặc hạn chế chạy nền.
- Trên PWA, lịch nhắc chạy bằng bộ hẹn giờ trong trang web. Thông báo chỉ đáng tin khi ứng dụng đang mở; iPhone có thể tạm ngưng trang khi khóa màn hình hoặc đóng ứng dụng.
- Muốn gửi nhắc hẹn khi PWA đã đóng cần thêm dịch vụ máy chủ gửi thông báo; dự án hiện chưa có dịch vụ đó.
- Sinh trắc học và cài APK là chức năng riêng của Android. iPhone dùng bản web và cập nhật theo lần triển khai GitHub Pages.

## Chạy và build

Cần cài Flutter stable. Android build cần Android Studio và Android SDK.

```powershell
flutter pub get
flutter analyze
flutter run
```

Build Android:

```powershell
flutter build apk --release --dart-define=UPDATE_REPOSITORY=tamduong10112005-svg/cam-nang-cham-vo-yeu
```

Build PWA cho GitHub Pages:

```powershell
flutter build web --release --base-href /cam-nang-cham-vo-yeu/app/ --dart-define=UPDATE_REPOSITORY=tamduong10112005-svg/cam-nang-cham-vo-yeu
```

- APK được tạo ở `build/app/outputs/flutter-apk/app-release.apk`.
- Tệp web được tạo ở `build/web/`.
- `UPDATE_REPOSITORY` là repository công khai theo dạng `tên_tài_khoản/tên_repository`; tham số này phục vụ trình kiểm tra cập nhật Android.

## GitHub Actions và phát hành

### Trang web và PWA

- Workflow `.github/workflows/pages.yml` build ứng dụng web và deploy lên GitHub Pages.
- Workflow chạy khi đẩy thay đổi trên nhánh `main` vào `lib/`, `assets/`, `web/`, `index.html`, `pubspec.yaml`, `pubspec.lock` hoặc chính workflow Pages; cũng có thể chạy thủ công trong **Actions**.
- Tệp `index.html` ở thư mục gốc là trang tải. Bản Flutter PWA được deploy dưới đường dẫn `/app/`.
- Trang công khai: [tamduong10112005-svg.github.io/cam-nang-cham-vo-yeu](https://tamduong10112005-svg.github.io/cam-nang-cham-vo-yeu/).

### APK Android

- Workflow `.github/workflows/release.yml` chạy thủ công từ **Actions → Build and publish Android release**.
- Workflow nhận tag release, kiểm tra tag khớp với phiên bản trong `pubspec.yaml`, build APK đã ký và tải tệp có tên chính xác `app-release.apk lên GitHub Release.
- Trình cập nhật trong ứng dụng cũng tìm đúng asset `app-release.apk`; giữ tên này như vậy cho mọi release.
- Trước khi phát hành, tăng phiên bản trong `pubspec.yaml`, đẩy commit và tạo tag có phiên bản khớp, ví dụ `version: 1.0.7+8` với tag `v1.0.7`. Sau đó chạy workflow và nhập tag.
- Các repository secrets cần thiết: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` và `ANDROID_STORE_PASSWORD`.
- Tạo `ANDROID_KEYSTORE_BASE64` cục bộ bằng PowerShell:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("android/upload-keystore.jks")) | Set-Clipboard
```

- Không đưa `android/upload-keystore.jks`, `android/key.properties`, mật khẩu hoặc APK/AAB vào Git.
- Mọi bản cập nhật APK cần dùng cùng khóa ký và cùng application ID như bản đã cài để Android cho phép cập nhật đè và giữ dữ liệu.
- Android yêu cầu người dùng xác nhận cài bản APK tải ngoài; ứng dụng không thể tự cài âm thầm.


## Giấy phép

Dự án này được cấp phép theo **PolyForm Noncommercial License 1.0.0**.

Bạn được phép sử dụng, nghiên cứu, thử nghiệm, chỉnh sửa và phân phối phần mềm cho các mục đích phi thương mại theo các điều kiện của giấy phép. Không được sử dụng phần mềm cho mục đích thương mại nếu chưa có sự cho phép riêng bằng văn bản từ chủ sở hữu bản quyền.

- Toàn văn giấy phép: [PolyForm Noncommercial License 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0/)
- Chủ sở hữu bản quyền: Dương Thành Tâm.
- SPDX-License-Identifier: `PolyForm-Noncommercial-1.0.0`

Các thư viện, framework, tài nguyên và thành phần của bên thứ ba vẫn tuân theo giấy phép riêng của chúng; giấy phép của dự án này không thay thế giấy phép của các thành phần đó.

- Danh mục dependency và thông báo bên thứ ba: [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
- Quy định đóng góp: [CONTRIBUTING.md](CONTRIBUTING.md).
