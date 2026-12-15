# Cẩm nang chăm vợ yêu

Ứng dụng Flutter tiếng Việt — “Hiểu nàng hơn – Yêu nàng đúng cách – Đồng hành trọn đời.” Nội dung cá nhân được lưu trên thiết bị; ứng dụng không cần tài khoản hay máy chủ dữ liệu.

## Tải và mở ứng dụng

- Android: tải APK mới nhất từ [GitHub Releases](https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/latest). Tên tệp phát hành chính thức là `app-release.apk`.
- iPhone: mở [trang ứng dụng web](https://tamduong10112005-svg.github.io/cam-nang-cham-vo-yeu/app/) bằng Safari, chọn Chia sẻ → Thêm vào MH chính để dùng như ứng dụng web (PWA). iOS không cài APK và bản này không được phân phối qua App Store.
- Trang tải chung: [Cẩm nang chăm vợ yêu](https://tamduong10112005-svg.github.io/cam-nang-cham-vo-yeu/). Trang tự trỏ tới release Android mới nhất; bản web được cập nhật sau mỗi lần GitHub Pages deploy thành công.

## Chức năng

- Trang chủ có lời chào tùy chỉnh và câu quan tâm ngẫu nhiên mỗi ngày. Có thể sửa lời chào, quản lý danh sách câu nói và chọn màu/chữ trong Hồ sơ.
- Quan tâm hôm nay dẫn tới đúng mục chăm sóc, chu kỳ, việc cần làm hoặc kỷ niệm.
- Sổ tay lưu món ăn, địa điểm, sở thích và nhật ký; có tìm kiếm, bộ lọc, yêu thích, ảnh cục bộ, thời điểm cập nhật và sắp xếp theo tên hoặc mới sửa.
- Địa điểm có tên, địa chỉ và đường dẫn riêng. Mở bản đồ dùng đường dẫn nếu có; nếu không, tìm theo địa chỉ mà không nối tên quán vào truy vấn.
- Chu kỳ lưu lịch sử, triệu chứng, tâm trạng và mức đau. Mục Kỳ kinh cá nhân lưu triệu chứng thường gặp của bạn và cách chăm sóc phù hợp, bên cạnh Cẩm nang phổ biến. Dự đoán chỉ để tham khảo, không chẩn đoán và không dùng để tránh thai.
- Nhắc nhở hỗ trợ lịch theo giờ/phút và lặp hằng ngày, hằng tuần, hằng tháng hoặc hằng năm; tìm kiếm, ẩn việc đã xong, và tách riêng "bật nhắc" với "hiện nội dung trên màn hình khóa".
- Tab Lịch mở lịch tháng và có lối vào Báo thức, Đi chơi, Chu kỳ và Nhắc nhở. Mục Nhắc nhở lọc theo kỷ niệm, việc cần làm, sức khỏe hoặc lịch hẹn.
- Vào **Lịch → Báo thức** để chọn giờ, chuông có sẵn hoặc tệp nhạc/ghi âm trên Android. Thanh trượt dùng âm lượng báo thức của máy. Nghe thử tối đa 7 giây. Mỗi báo thức có thể reo 30 giây, 1, 3, 5, 10 phút hoặc đến khi tắt. Nút **Reo lại sau** dùng khoảng 5, 10, 15 hoặc 30 phút. Lịch cũ mặc định reo 1 phút và reo lại sau 10 phút.
- Trên Android, bấm **Tắt báo thức** hoặc **Reo lại sau … phút** ngay trên thông báo. Trong phần sửa báo thức, chọn **Cho phép toàn màn hình khi khóa máy** nếu thiết bị yêu cầu cấp quyền. Android quyết định hiển thị toàn màn hình hoặc thông báo. Tự dừng theo thời lượng cần Android 8 trở lên. Trên PWA, giữ tab mở để phát chuông và dùng các nút trong app.
- Lịch nhắc theo tháng hoặc năm sẽ bỏ qua ngày không tồn tại (ví dụ ngày 31 trong tháng 2).
- Kỷ niệm hỗ trợ nhắc trước ngày; việc chăm sóc có ưu tiên và trạng thái; có thể quản lý tháng mùa mưa.
- Lịch đi chơi cho phép tạo nhiều kế hoạch, sắp xếp lại thứ tự, thêm các điểm đến theo khung giờ, ghi chú, địa chỉ/liên kết, ảnh và chi phí; có tổng chi phí và chia sẻ lịch trình.
- Hồ sơ có biệt danh, PIN, sinh trắc học nếu thiết bị hỗ trợ, sao lưu/khôi phục dữ liệu và cài đặt giao diện.
- Màu giao diện có thể chọn trên dải màu tùy ý; có lựa chọn màu chữ và phông chữ.
- Giao diện theo chế độ sáng/tối của hệ điều hành. Ô "Gợi ý chăm sóc theo mùa" ở Trang chủ mở trang gợi ý theo mùa riêng, có chỉnh tháng mùa mưa.

## Quyền riêng tư và giới hạn

- Dữ liệu ứng dụng lưu riêng trên thiết bị; Android và PWA trên iPhone có vùng lưu trữ riêng, không tự đồng bộ với nhau. Muốn chuyển dữ liệu giữa Android và iPhone, hãy xuất bản sao lưu trên máy này rồi nhập trên máy kia.
- Android: danh sách ghi chú, lịch, báo thức và cài đặt riêng tư được mã hóa AES-GCM, khóa lưu trong kho bảo mật của hệ điều hành; ảnh lưu trong vùng riêng của ứng dụng nhưng chưa được mã hóa riêng. Sao lưu tự động và chuyển dữ liệu sang máy khác của Android bị tắt (`allowBackup=false`), nên muốn chuyển dữ liệu phải dùng bản sao lưu thủ công.
- Web/PWA: dữ liệu nằm trong bộ nhớ trình duyệt (localStorage) trên thiết bị, khóa mã hóa cũng nằm trên thiết bị; ảnh là dữ liệu nền base64 trong bộ nhớ trình duyệt, không phải tệp riêng. Ảnh lớn được thu nhỏ còn tối đa 1600 px và nén JPEG trước khi lưu để tránh đầy bộ nhớ trình duyệt.
- Tệp sao lưu có thể chứa dữ liệu cá nhân và ảnh, vì vậy cần lưu ở nơi riêng tư.
- Thông báo Android có thể bị trì hoãn bởi chế độ tiết kiệm pin hoặc cài đặt của hệ điều hành. PWA trên iPhone chịu giới hạn thông báo và chạy nền của iOS/Safari.
- Báo thức Android dùng quyền hẹn giờ chính xác (`SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM`). Nếu hệ thống chưa cấp, ứng dụng tự chuyển sang chế độ gần đúng và báo cho bạn biết; báo thức có thể reo trễ vài phút. PWA không thể reo khi tab đã đóng.
- Cài APK Android mới giữ dữ liệu khi cùng package ID và cùng khóa ký. Android vẫn yêu cầu người dùng xác nhận cài đặt APK.
- iPhone chạy PWA, không phải ứng dụng native; thay đổi web được nhận khi tải lại trang sau khi GitHub Pages cập nhật.

## Phát hành và cập nhật

- Mã nguồn: [GitHub repository](https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu); nhật ký thay đổi tại [CHANGELOG.md](CHANGELOG.md), chính sách bảo mật tại [SECURITY.md], giấy phép bên thứ ba tại [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).
- Mỗi Android release dùng tag phiên bản trùng với `version` trong `pubspec.yaml`: nếu `pubspec.yaml` ghi `1.0.13+14` thì tag là `v1.0.13` (bỏ phần `+build`). Workflow kiểm tra tag khớp phiên bản và dừng nếu lệch, sau đó chạy analyze/test rồi mới tạo release và đính kèm `app-release.apk`.
- Ứng dụng Android có mục **Hồ sơ → Cập nhật ứng dụng** để kiểm tra release mới. Tệp APK được đối chiếu SHA-256 với `digest` do GitHub công bố trước khi cài; sai mã kiểm tra sẽ bị từ chối. Người dùng xác nhận cài đặt trên Android; ứng dụng không thể tự cài âm thầm.
- Workflow **Build and publish web app** tạo bản PWA và trang tải trên GitHub Pages từ nhánh `main`.
- Build Android release cần khóa ký hợp lệ. Quy trình phát hành dừng nếu thiếu thông tin ký. Khóa ký Android và mật khẩu là bí mật; không đưa `android/upload-keystore.jks`, `android/key.properties`, APK/AAB hoặc mật khẩu vào Git.

## Build từ mã nguồn

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=UPDATE_REPOSITORY=tamduong10112005-svg/cam-nang-cham-vo-yeu
flutter build web --release --base-href /cam-nang-cham-vo-yeu/app/ --dart-define=UPDATE_REPOSITORY=tamduong10112005-svg/cam-nang-cham-vo-yeu
```

- Môi trường đã kiểm thử: Flutter stable 3.50.x (Dart 3.14) và JDK 21. AGP 9.x dùng lint engine biên dịch cho Java 21; build APK trên JDK 17 sẽ lỗi `NoSuchMethodError` ở `lintVitalAnalyzeRelease`, nên đặt `JAVA_HOME` trỏ tới JDK 21 trước khi build.
- Cả hai workflow trên GitHub đều chạy `flutter pub get`, `flutter analyze` và `flutter test` trước bước build; job dừng ngay nếu analyze hoặc test đỏ.

- APK được tạo ở `build/app/outputs/flutter-apk/app-release.apk`.
- Bản web được tạo trong `build/web/`.
- Build iOS native cần macOS và Xcode; môi trường Windows này phát hành bản iPhone dưới dạng PWA.
