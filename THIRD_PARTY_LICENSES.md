# Third-party notices and licenses

This inventory is based on the committed `pubspec.yaml` and `pubspec.lock` snapshot. It records direct package dependencies and selected upstream license metadata. It is not a complete license bundle for the final APK/PWA.

## Application license

Original project code is licensed under PolyForm Noncommercial License 1.0.0 (see [LICENSE](LICENSE)). That license does not relicense dependencies, SDKs, platform components, bundled data, fonts, icons, or other third-party materials.

## Direct runtime dependencies

Versions are taken from the committed `pubspec.lock`. License labels are based on upstream pub.dev package license/metadata pages. Some package pages currently show a newer release than the locked version; verify the actual package archive used for each release.

| Package | Locked version | Upstream license metadata | License/source |
|---|---:|---|---|
| shared_preferences | 2.5.3 | BSD-3-Clause | https://pub.dev/packages/shared_preferences/license |
| material_ui | 1.11.1 | BSD-3-Clause | https://pub.dev/packages/material_ui |
| flutter_local_notifications | 23.0.4 | BSD-3-Clause | https://pub.dev/packages/flutter_local_notifications/license |
| timezone | 0.11.2 | BSD-2-Clause | https://pub.dev/packages/timezone/license |
| flutter_timezone | 5.1.1 | Apache-2.0 | https://pub.dev/packages/flutter_timezone |
| path_provider | 2.1.6 | BSD-3-Clause | https://pub.dev/packages/path_provider/license |
| share_plus | 13.3.1 | BSD-3-Clause | https://pub.dev/packages/share_plus/license |
| file_picker | 13.4.1 | MIT | https://pub.dev/packages/file_picker/license |
| local_auth | 3.0.2 | BSD-3-Clause | https://pub.dev/packages/local_auth/license |
| crypto | 3.0.8 | BSD-3-Clause | https://pub.dev/packages/crypto/license |
| flutter_secure_storage | 11.2.0 | BSD-3-Clause | https://pub.dev/packages/flutter_secure_storage/license |
| cryptography | 2.9.0 | Apache-2.0 | https://pub.dev/packages/cryptography/license |
| image_picker | 1.2.4 | BSD-3-Clause; its published license bundle also contains Apache-2.0 terms for aFileChooser | https://pub.dev/packages/image_picker/license |
| url_launcher | 6.3.3 | BSD-3-Clause | https://pub.dev/packages/url_launcher/license |

## Development dependencies and SDK

- `flutter_test` is supplied by the Flutter SDK.
- `flutter_lints` 5.0.0 is a development dependency; verify and retain its upstream license if redistributing its source.
- Flutter/Dart SDK, Android Gradle plugins, Android SDK components, browser APIs and operating-system frameworks have their own licenses and notices. They are not covered by this repository's PolyForm license.

## Transitive dependencies and binary releases

The lockfile also resolves many transitive packages and platform-specific implementations. This first-pass document does not enumerate all of their license texts. Before distributing APKs or other binaries:

1. Generate a full third-party notice bundle from the exact locked dependency set and build environment.
2. Inspect Android, web and any other platform-specific notices included in the output.
3. Include the required copyright notices, license texts and disclaimers in the distribution or accompanying documentation.
4. Re-run the review whenever `pubspec.lock`, native Gradle/Pod dependencies or bundled assets change.

## Assets and provenance

The repository contains PNG and SVG files under `assets/`, `web/` and Android resource directories. Their presence in this repository does not itself establish authorship or redistribution rights. Confirm whether each asset is original, generated from an owned source, or third-party; record attribution/license/source before release. Do not apply PolyForm to assets unless their rights permit it.

## Scope and limitations

This is a first-pass source/dependency inventory, not a legal opinion or certification of full third-party compliance. Package metadata can change; the exact license text in the package archive used for a release is the controlling evidence. Keep the original third-party license notices; never replace them with this project's PolyForm license.
