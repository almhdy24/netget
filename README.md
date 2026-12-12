# NetGet

NetGet is a Flutter download manager for Android with English and Arabic layouts. It targets API 36 and supports Android 7.0 and later. The Android package remains `com.elmahdi.netget`.

## Downloads

- Add HTTP and HTTPS links manually, from the clipboard, or through Android’s share sheet. Batch import accepts newline-separated links and plain text files.
- Pause, resume, retry, prioritize, and schedule transfers. Safe resume depends on the host providing byte ranges and a matching validator. Some links require a fresh transfer.
- Apply global and per-file speed limits, Wi-Fi or charging restrictions, and daily or monthly mobile data limits. NetGet estimates application payload usage, including bytes received again after interruption. Carrier billing can differ.
- Optionally verify a file against an expected SHA-256 checksum. Transfer completion and checksum verification are separate.
- Finished files are kept in app-owned storage. Open or share a file from its row, or choose **Save a copy** to export it through Android’s file picker.
- Android can stop background transfers. NetGet can resume eligible transfers from its last durable checkpoint when it opens again.

## Architecture

| Layer | Responsibility |
|---|---|
| [Flutter UI](lib/ui) | Download queue, forms, details, reports and settings |
| [Download manager](lib/services/download_manager.dart) | Task commands, admission, recovery and notification state |
| [HTTP transport](lib/services/download_http_transport.dart) and [transfer engine](lib/services/multi_connection_downloader.dart) | Validated redirects and ranges, bounded workers, bandwidth and checkpoints |
| [SQLite repository](lib/data/sqlite_download_repository.dart) | Download records, segment state, schema migrations and usage ledger |
| [Storage service](lib/services/storage_service.dart) | Staging, file finalization and Android picker bridge |
| [Android service](android/app/src/main/kotlin/com/elmahdi/netget/DownloadService.kt) | Foreground notification, platform network events and notification actions |

Optional usage analytics are off by default. Enabled analytics use generated installation and session identifiers. See the [data disclosure](docs/play_data_safety_facts.md).

## Verification and build

Code analysis and Flutter tests run in [Android CI](.github/workflows/android-build.yml). Use the [Release workflow](.github/workflows/release.yml) with `dry_run=true` for signed candidate artifacts without a published GitHub release. The workflow uses the configured upload key and verifies signatures, application metadata and 16 KB alignment before artifact upload.

Download the universal APK to the device and open it to install. An upgrade requires the same signing certificate as the installed APK. Google Play installs may use a distinct Play app-signing key. Use the AAB for a Play Console upload after checking Data safety, target version, background behavior, and the highest versionCode already used on any track.

See the [2.0 engineering notes](docs/netget-2-engineering.md).
