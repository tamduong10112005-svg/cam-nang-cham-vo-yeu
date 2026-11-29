# Third-party notices and licenses

This file records third-party software dependencies identified from `pubspec.yaml` and `pubspec.lock` for the published source snapshot. It is not a substitute for the complete license texts shipped by each upstream package.

## Application license

Original project code is licensed under PolyForm Noncommercial License 1.0.0 (see [LICENSE](LICENSE)). This license does not relicense dependencies, SDKs, platform components, bundled data, fonts, icons, or other third-party materials.

## Direct Flutter/Dart dependencies

Versions below are from the committed `pubspec.lock`. License identifiers/labels were checked against the package's pub.dev license page where a current page was available. Re-check exact version metadata before each release.

| Package | Locked version | License indicated by upstream metadata | Evidence |
|---|---:|---|---|
| shared_preferences | 2.5.3 | BSD-3-Clause | https://pub.dev/packages/shared_preferences/license |
| material_ui | 1.11.1 | BSD-3-Clause | https://pub.dev/packages/material_ui |
| flutter_local_notifications | 23.0.4 | BSD-3-Clause | https://pub.dev/packages/flutter_local_notifications |
| timezone | 0.11.2 | BSD-style license; verify exact release text | https://pub.dev/packages/timezone/license |
| flutter_timezone | 5.1.1 | Apache-2.0 | https://pub.dev/packages/flutter_timezone |
| path_provider | 2.1.6 | BSD-3-Clause | https://pub.dev/packages/path_provider/license |
| share_plus | 13.3.1 | BSD-3-Clause | https://pub.dev/packages/share_plus/license |
| file_picker | 13.4.1 | MIT | https://pub.dev/packages/file_picker |
| local_auth | 3.0.2 | BSD-3-Clause | https://pub.dev/packages/local_auth |
| crypto | 3.0.8 | Not independently confirmed in this review | https://pub.dev/packages/crypto |
| flutter_secure_storage | 11.2.0 | BSD-3-Clause | https://pub.dev/packages/flutter_secure_storage |
| cryptography | 2.9.0 | Not independently confirmed in this review | https://pub.dev/packages/cryptography |
| image_picker | 1.2.4 | BSD-style license | https://pub.dev/packages/image_picker/license |
| url_launcher | 6.3.3 | BSD-3-Clause | https://pub.dev/packages/url_launcher/license |

## Transitive dependencies and SDK/platform components

The lockfile contains additional transitive packages, and Flutter plugins can bundle or invoke platform-specific Android, iOS, Windows, macOS, Linux and web components. This initial inventory does not enumerate or reproduce every transitive license text. Before distributing binaries, generate a complete license bundle from the exact build environment and inspect native platform notices as well.

Useful official Dart/Flutter guidance:
- https://dart.dev/tools/pub/package-layout
- https://pub.dev/help/api

## Distribution requirements

When distributing source or binaries, comply with each third-party license's conditions, including retaining copyright notices, license texts and disclaimers where required. Do not replace an upstream license with this repository's PolyForm license.

## Scope and limitations

This inventory is a first-pass record, not a legal opinion or certification of full third-party compliance. Exact license texts and versions must be checked against the package archives used to build the release. Assets in `assets/`, `web/`, and native platform directories also require provenance checks; repository contents alone do not establish that their licenses are owned by the project author.
