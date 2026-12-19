# Chính sách bảo mật

## Mô hình dữ liệu
- App hoạt động **offline-first**: không có máy chủ tài khoản, không gửi dữ liệu cá nhân ra ngoài, không có SDK quảng cáo hay phân tích.
- Danh sách ghi chú, lịch nhắc, báo thức và cài đặt riêng tư trên Android được mã hóa AES-GCM; khóa sinh ra trên thiết bị và lưu trong kho bảo mật hệ điều hành (FlutterSecureStorage).
- Android dùng khóa riêng trong Android Keystore để mã hóa bản lịch chạy nền. Khi bật **Hiện nội dung thông báo**, tiêu đề và ghi chú có thể xuất hiện trên màn hình khóa. Tắt tùy chọn này để ẩn nội dung lịch.
- PIN mở app được băm PBKDF2-HMAC-SHA256 (120.000 vòng), không lưu PIN thô.
- Ảnh lưu trong vùng riêng của ứng dụng nhưng **chưa mã hóa riêng**; bản web/PWA lưu dữ liệu trong bộ nhớ trình duyệt và khóa cũng nằm trên thiết bị — không nên coi là bảo mật trước người có quyền truy cập vật lý vào trình duyệt.

## Phát hiện và báo cáo lỗi
- Nếu phát hiện lỗi bảo mật (lộ dữ liệu, lỗi xác thực PIN, tệp APK không khớp hash, lỗi vượt quyền lưu trữ), hãy mở một mục Issues riêng tư hoặc liên hệ người maintainer qua email được ghi trong hộp thoại Giới thiệu/Quyền riêng tư của app khi có.
- Mong muốn phản hồi trong vòng 7 ngày; vui lòng không công khai PoC trước khi bản sửa được phát hành.

## Khuyến nghị vận hành
- Chỉ cài APK từ GitHub Release chính thức của repo; app tự đối chiếu SHA-256 trước khi cài bản cập nhật.
- Bật PIN/khóa sinh trắc học trong Hồ sơ để bảo vệ dữ liệu khi mượn máy.
- Thường xuyên dùng Sao lưu dữ liệu trước khi đổi máy; tệp JSON xuất thủ công và bản tạm trước khi khôi phục trên Android chứa dữ liệu chưa mã hóa. Hãy cất tệp xuất ở nơi riêng tư.
- Không chia sẻ tệp sao lưu hoặc ảnh chụp dữ liệu nhạy cảm lên mạng công khai.

## Phạm vi không thuộc bảo mật
- Sai lệch dự đoán chu kỳ mang tính tham khảo; không phải công cụ y tế, không dùng để tránh thai hay chẩn đoán.
- Rủi ro mất máy vật lý: người có thể gỡ ứng dụng hoặc truy cập kho dịch vụ của thiết bị; khóa máy và PIN là lớp bảo vệ chính.
