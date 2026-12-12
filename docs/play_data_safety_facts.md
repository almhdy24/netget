# NetGet Google Play Data safety

NetGet keeps downloads, file names, URLs, paths, queue state and segment checkpoints on the device. The SQLite repository migrates the legacy JSON task store. Android saves new files under app-owned download storage and grants file-specific access through FileProvider when the user opens or shares a file. Device settings and mobile-data usage limits are local. NetGet has no user accounts, ads, location collection or advertising identifier integration.

Downloads connect directly to the origin or redirect destination selected by the link. Users may also choose HTTP links and local Nearby Share. These transfers can be unencrypted. AlmHdy Analytics sends telemetry to `api.almhdy24.com` over HTTPS only when a build has an analytics project key and the user consents. Analytics are off by default.

| Play data type | Optional use when analytics is enabled |
|---|---|
| App interactions | App opens, named screens, feature and settings events |
| Crash logs and diagnostics | Error types, download failure categories, elapsed time, byte counts and app or platform version |
| Device or other identifiers | Generated installation and session identifiers |

Raw file URLs, filenames, paths, credentials, raw exception text and stack traces are excluded from analytics payloads. Turning analytics off after opting in clears the pending buffer and sends the installation identifier to the HTTPS opt-out endpoint. Launching with analytics disabled sends no opt-out request. Confirm retention and deletion handling for previously uploaded events with the backend before making a deletion guarantee in Play Console.

The public [privacy policy](https://almhdy24.com/products/netget/privacy.html) and the Play Console form must describe the enabled analytics configuration. Review merged-manifest permissions and disclosures from every distributed track before submission.
