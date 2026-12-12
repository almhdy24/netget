# NetGet 2.0 engineering notes

## Problems found

- Metadata checks could report resume support from headers without requesting a range. Transfers had separate HTTP behavior from the link inspector.
- Per-host connection limits influenced segment planning but were not enforced while multiple jobs and redirects overlapped.
- Pause, delete and replacement-link commands could overlap reads, writes or finalization. A crash after moving a file could leave its database record incomplete.
- Data budgets used differences in saved progress. Those differences miss data transferred again after a retry. Daily limits and charging rules were missing.
- Settings used a single modal. Advanced controls crowded the add sheet, the destination field was ignored, and diagnostics showed signed links in logs.

## Implementation

- `DownloadHttpTransport` owns URL and redirect validation. Cross-origin redirects drop application headers except Range and If-Range. HTTPS downgrade and embedded URL credentials are rejected. Sidecar reads are size bounded.
- `DownloadManager` serializes commands per task and retains an owner through shutdown and finalization. `MultiConnectionDownloader` enforces host slots, bounded retries, content identity and byte boundaries. The global and per-task token buckets share throughput limits across workers.
- SQLite schema 2 adds transfer options with compatible defaults. A finalization destination is saved before moving a staged file. Recovery checks durable segment completion, file size and an expected hash where available. Destination conflicts preserve the existing file.
- Transfer rules include retry count, task priority, per-file limits, charging, and daily and monthly budgets. Android network and charging events refresh policy. Slow or rejected transfers retain only durable, validated progress.
- The mobile dashboard has a dedicated add action, status filters and contextual controls. The add screen keeps its footer above the keyboard and places transfer options in a disclosure. Batch import adds previews, deduplication, validation and error counts. The settings routes, transfer states, storage actions, and technical details have Arabic and English labels.
- Android uses a scoped FileProvider and system document picker. Users can rename a completed file or export a copy. Notification actions stop active transfers without deleting their partial files.
- Diagnostics redact URLs. Certificate validation uses platform trust, analytics remain opt-in, and Android's manifest excludes broad storage and media permissions. The 72 hosted Pub package versions in the lockfile were checked against OSV. The query returned zero matching advisory entries. This did not scan Android SDK or Gradle dependencies.

## Verification scope

The regression suite covers HTTP validators and redirects, byte-for-byte recovery, download checkpoints, shared throttling, data policy, and SQLite history. Added tests check redirect header isolation, schema-1 migration, finalization recovery, 64-bit segment boundaries, and an Arabic dark dashboard at 320 dp with enlarged text. GitHub Actions is the source of build and test results.

## Remaining work before a stable 2.0 release

- Verify Android behavior on actual devices, including battery restrictions, network switching, file pickers, and an in-place upgrade from the Play-signed app.
- A device reboot does not start a data-sync foreground service. Interrupted transfers recover on the next eligible app launch.
- Direct SAF destination writing, stored mirror health scores, and individual settings for each line in a batch remain outside this beta. Export uses the system picker after download. Mirror failover starts a clean transfer and checks a trusted user-supplied hash where configured.
- Transfer usage is application payload accounting. It excludes some network overhead and can lag a short interval. Android and carrier counters can differ.
- Validate the published privacy page, Play disclosures, and versionCode before uploading. The beta workflow produces artifacts only.
