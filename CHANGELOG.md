# Nhật ký thay đổi

Định dạng theo [Keep a Changelog](https://keepachangelog.com/vi-VN/1.1.0/); phiên bản theo [Semantic Versioning](https://semver.org/lang/vi/). Tag APK đặt theo tiền tố `v` và khớp phần `version` trong `pubspec.yaml` (phần `+build` là mã tăng dần của Android).

## [Unreleased]

## [1.0.24]
**Ngày 19/12/2026 · Bản dựng 26**

- Báo thức dùng chữ đen trên nền sáng. Khi màn hình tắt và điện thoại còn bật nguồn, Android có thể bật sáng toàn màn hình. Vuốt lên hoặc nhấn **Tắt báo thức** để dừng lần đang reo. Lịch lặp vẫn được giữ.
- Báo thức mặc định nhắc trước 1 giờ. Bạn có thể đổi khoảng nhắc, tắt nhắc sớm hoặc chọn **Bỏ qua lần tới** ngay trên thẻ báo thức.
- Lịch hẹn, kỷ niệm, sức khỏe và việc chăm sóc có thêm mốc nhắc theo ngày giờ riêng và mốc nhắc sát giờ. Chọn **Tắt lần này** trên thông báo sớm để bỏ các mốc còn lại của lần đó.
- Android lưu lịch chạy nền dưới dạng mã hóa và đặt lại lịch khi máy khởi động lại. Màn hình sửa báo thức cho biết trạng thái quyền toàn màn hình.
- Web và iPhone hỗ trợ nhắc sớm, bỏ qua và vuốt lên để tắt khi ứng dụng đang mở.

**Sau khi cập nhật** hãy mở ứng dụng một lần để làm mới lịch. Trên Android, vào **Lịch → Báo thức → Sửa → Toàn màn hình khi khóa máy** và chọn **Cho phép** nếu cần. Trên iPhone, tải lại trang web và giữ tab mở để nhận nhắc.

## [1.0.23]
- Nghe thử chuông tối đa 7 giây. Chọn thời gian reo 30 giây, 1, 3, 5, 10 phút hoặc đến khi tắt cho từng báo thức.
- Chọn reo lại sau 5, 10, 15 hoặc 30 phút. Trên Android, có thể tắt hoặc hẹn reo lại ngay trên thông báo. Màn hình khóa có nút Tắt báo thức lớn khi thiết bị cho phép hiển thị toàn màn hình.
- Sửa cách tính ngày nhắc kỷ niệm và lịch lặp, kể cả ngày cuối tháng và lịch bắt đầu trong tương lai trên web.
- Tự hoàn tác nếu quá trình khôi phục dữ liệu bị gián đoạn. Phân biệt lỗi nhập dữ liệu với lỗi đặt lại lịch nhắc.

## [1.0.22]
- Bản dựng 24 thêm tiền tố CNCV, ngày giờ sao lưu và phiên bản ứng dụng vào tên tệp sao lưu.
- Thêm mục Hỏi nhau trong Sổ tay. Người đặt câu hỏi có câu trả lời hiện trước, kèm trạng thái chờ từng người. Hỗ trợ nội dung nhiều dòng, emoji và bản sao lưu.

## [1.0.21]
- Sửa lỗi bản ghi âm AAC bị làm mờ trong trình chọn tệp cho chuông báo thức. App kiểm tra định dạng và dung lượng sau khi chọn.

## [1.0.20]
- Hiển thị tiến độ tải APK theo phần trăm và dung lượng, cho hủy hoặc thử lại. Kiểm tra cập nhật mỗi lần mở hoặc quay lại app nếu đã bật tự kiểm tra.
- Chuông và rung tự dừng sau một phút trên Android 8 trở lên. Nghe thử phát một lần. Thanh âm lượng dùng âm lượng báo thức của máy và có thể chọn tệp âm thanh cá nhân.
- Tách ghi chú triệu chứng và cách chăm sóc cá nhân khỏi cẩm nang kỳ kinh phổ biến.

## [1.0.19]
- Rút thanh điều hướng còn Trang chủ, Lịch, Sổ tay và Hồ sơ. Tab Lịch mở lịch tháng và chứa màn quản lý Báo thức, Đi chơi, Chu kỳ và Nhắc nhở.
- Nhắc nhở có bộ lọc kỷ niệm, việc cần làm, sức khỏe và lịch hẹn.

## [1.0.18]
- Thêm lịch cá nhân theo tháng, gom báo thức, lịch hẹn, đi chơi và chu kỳ. Thêm mục từ ngày đang chọn.
- Cho gắn ngày cho chuyến đi mới và đã lưu.
- Thêm cẩm nang kỳ kinh với cách tự chăm sóc, dấu hiệu cần đi khám và nguồn y tế.

## [1.0.17] — 2026-12-11
- Đặt báo thức một lần theo ngày trên lịch và kiểm tra ngày giờ trước khi lưu.
- Android dùng lịch báo thức hệ thống khi có quyền chính xác. Thêm nút thử thông báo, kiểm tra âm lượng và mở cài đặt thông báo.

## [1.0.15] — 2026-12-10
- Sửa luồng báo thức Android có thể mở màn hình đen và làm chuông ngừng sớm. Thông báo báo thức có nút Tắt và Ngủ thêm 10 phút.

## [1.0.14] — 2026-12-10
- Thêm tám phông chữ tiếng Việt và xem trước trong Hồ sơ.
- Chọn ảnh nền từ thư viện hoặc quay lại dùng màu giao diện.
- Android tự kiểm tra bản cập nhật theo chu kỳ 5 giờ khi mở hoặc đang dùng app.

## [1.0.13] — 2026-12-10
- Chọn giao diện sáng hoặc tối ngay trong Hồ sơ; mặc định dùng giao diện sáng, không phụ thuộc chế độ điện thoại.
- Nội dung chia sẻ lịch trình giữ đúng thứ tự khung giờ đang hiển thị trong app.

## [1.0.12] — 2026-12-04

### Bảo mật
- APK cập nhật đối chiếu SHA-256 với `digest` GitHub công bố trước khi cài; sai hash sẽ xóa tệp và từ chối cài.
- Khôi phục sao lưu: validate toàn bộ dữ liệu trước khi ghi đè; ảnh/hồ sơ cũ được giữ nguyên khi tệp sao lưu sai định dạng.
- Lỗi giải mã danh sách không còn xóa trắng dữ liệu: giữ lại dữ liệu cũ và báo trạng thái qua thông báo trong app.
- Xóa toàn bộ dữ liệu sẽ xoay lại khóa mã hóa mới; Android chặn auto-backup hệ thống (`allowBackup=false` + `dataExtractionRules`).

### Tính năng
- Thêm **Báo thức** trong tab Nhắc nhở: một lần / hằng ngày / theo thứ trong tuần / hằng tháng / hằng năm; nhãn, rung, ba âm báo có nghe thử, thanh chỉnh âm lượng loa báo thức; trên Android reo toàn màn hình kể cả khi khóa máy.
- Chế độ tối; tách tùy chọn "Bật nhắc" và "Hiện nội dung trên màn hình khóa".
- Chọn thủ công chế độ **Sáng / Tối / Theo hệ thống** trong Hồ sơ; lựa chọn được lưu trong bản sao lưu.
- Chu kỳ: độ dài trung bình từ lịch thực tế và cửa sổ dễ thụ thai tham khảo (không dùng để tránh thai, không chẩn đoán).
- Nhắc nhở: ô tìm kiếm, bộ lọc "Ẩn việc đã xong"; ghi nhớ có dấu thời gian cập nhật.
- Ảnh lưu theo đuôi thật (PNG/JPG/WebP), bản web nén ảnh trước khi lưu; kiểm tra cập nhật tự động giới hạn 24 giờ/lần.

### Sửa lỗi
- Sửa test shell 6 tab; dọn cảnh báo analyzer thừa biến; hủy lịch thông báo sau khi xóa toàn bộ dữ liệu.
- CI (APK và web Pages) chạy `flutter analyze` và `flutter test` trước khi build.
- Điều hướng gợi ý theo mùa mở trang riêng; bỏ nội dung placeholder chưa điền trong hộp thoại riêng tư.

## [1.0.11] — 2026-12-02
- Hiển thị số phiên bản thật của thiết bị thay vì giá trị gõ cứng.
- Hoàn thiện luồng tải APK cập nhật từ GitHub Release và trang tải GitHub Pages.

## [1.0.10]
- Dùng JDK 21 trong CI build Android release; cập nhật cấu hình AGP/Kotlin.

## [1.0.9]
- Exclude thư mục `web/**` khỏi analyzer khi Flutter 3.50 tự migrate cấu hình.

## [1.0.8] trở về trước
- Các bản xây dựng nền tảng: mã hóa AES-GCM danh sách dữ liệu, PIN PBKDF2 và khóa sinh trắc học, sao lưu/khôi phục, lịch chu kỳ tham khảo, danh sách điểm hẹn và sổ tay yêu thích, bản PWA cho iPhone.

[Unreleased]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/compare/v1.0.24%2B26...HEAD
[1.0.24]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.24%2B26
[1.0.23]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.23%2B25
[1.0.22]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.22%2B24
[1.0.21]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.21
[1.0.20]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.20
[1.0.19]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.19
[1.0.18]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.18
[1.0.17]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.17
[1.0.15]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.15
[1.0.14]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.14
[1.0.13]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.13
[1.0.12]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.12
[1.0.11]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.11
[1.0.10]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.10
[1.0.9]: https://github.com/tamduong10112005-svg/cam-nang-cham-vo-yeu/releases/tag/v1.0.9
