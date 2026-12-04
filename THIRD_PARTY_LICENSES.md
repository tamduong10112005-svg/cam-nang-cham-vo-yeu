# Third-party notices and licenses

Tài liệu này liệt kê phụ thuộc trực tiếp của bản phát hành và trỏ tới tệp gộp giấy phép đầy đủ cho bộ phụ thuộc đã khóa trong `pubspec.lock`.

## Application license

Mã nguồn gốc của dự án thuộc PolyForm Noncommercial License 1.0.0 (xem [LICENSE](LICENSE)). Giấy phép này không chuyển quyền của các gói phụ thuộc, SDK, thành phần nền tảng, font/icon dữ liệu đi kèm.

## Giấy phép gộp cho bản dựng

- Toàn bộ văn bản LICENSE/COPYING/NOTICE của các gói Pub trong `pubspec.lock` được gộp tại [THIRD_PARTY_LICENSES_FROM_PUB.txt](THIRD_PARTY_LICENSES_FROM_PUB.txt) (sinh từ bộ cache khóa chính xác khi build).
- Chạy lại quá trình gộp sau `flutter pub upgrade` hoặc khi thay đổi `pubspec.lock`; tệp này không được áp giấy phép PolyForm.

## Direct runtime dependencies (theo `pubspec.lock`)

| Package | Locked version | Nguồn giấy phép |
|---|---:|---|
| shared_preferences | 2.5.6 | BSD-3-Clause — xem bundle |
| material_ui | 1.11.1 | BSD-3-Clause — xem bundle |
| flutter_local_notifications | 23.0.4 | BSD-3-Clause — xem bundle |
| timezone | 0.11.2 | BSD-2-Clause — xem bundle |
| flutter_timezone | 5.1.1 | Apache-2.0 — xem bundle |
| path_provider | 2.1.6 | BSD-3-Clause — xem bundle |
| share_plus | 13.3.1 | BSD-3-Clause — xem bundle |
| file_picker | 13.4.1 | MIT — xem bundle |
| local_auth | 3.0.2 | BSD-3-Clause — xem bundle |
| crypto | 3.0.8 | BSD-3-Clause — xem bundle |
| flutter_secure_storage | 11.2.0 | BSD-3-Clause — xem bundle |
| cryptography | 2.9.0 | Apache-2.0 — xem bundle |
| image_picker | 1.2.4 | BSD-3-Clause (bundle nền tảng có thể kèm điều khoản Apache-2.0 cho aFileChooser) |
| image | 4.13.1 | MIT — xem bundle |
| url_launcher | 6.3.3 | BSD-3-Clause — xem bundle |
| audioplayers | 6.8.1 | MIT — xem bundle |

## Development dependencies and SDK

- `flutter_test`, `flutter_lints 5.0.0` thuộc công cụ phát triển; `flutter_lints` không đóng gói vào APK.
- Flutter/Dart SDK, Android Gradle plugin, Android SDK và framework trình duyệt có giấy phép riêng (BSD/Apache) và không thuộc phạm vi PolyForm của repo.

## Transitive dependencies

Các gói trung gian và phần triển khai theo nền tảng (`audioplayers_android`, `shared_preferences_android`, `image_picker_android` …) được liệt kê đầy đủ trong tệp gộp; giữ nguyên nguyên văn thông báo giấy phép gốc, không thay thế bằng giấy phép của dự án.

## Assets and provenance

- Icon tĩnh (`web/icons`, PNG mipmap, vector adaptive mới) và tệp âm thanh báo thức trong `android/app/src/main/res/raw` / `assets/sounds` cần ghi rõ nguồn gốc trước khi phân phối thương mại; bản cá nhân/phi lợi nhuận giữ attribution theo từng gói.
- Thay đổi asset phải cập nhật lại ghi chú nguồn trong tài liệu này.

## Scope and limitations

Đây là bản kiểm kê kèm văn bản giấy phép từ bản dựng; metadata trên pub.dev có thể mới hơn phiên bản khóa, văn bản trong chính gói được dùng là bằng chứng chính. Không dùng giấy phép dự án thay cho giấy phép bên thứ ba.
