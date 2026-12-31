# 02  Technical requirements

Use the existing Flutter app with Dart null safety for Android and iOS. Preserve the other generated targets without promising support. Develop in VS Code with the Flutter extension, track the application lockfile and put environment-specific configuration outside Git. Use separate Firebase projects for development, staging and production only after provisioning approval.

## Quality targets

| Requirement | How we will know |
| --- | --- |
| N01 | Test denied cross-account reads and writes, suspended accounts and racing acceptance against server code. |
| N02 | Inventory data access. No exact address in browse results, logs or analytics. Verify retention, export and deletion with private media and backups. |
| N03 | Test manual fallback, denied permission, large type, VoiceOver and TalkBack. Refuse stale inventory at confirmation. |
| N04 | Reopen an interrupted booking. Recover committed state with push off and retries. Exercise a restore with synthetic records. |
| N05 | Proposed search p95 below 800 ms for 20 concurrent users and 10,000 sample offers. Report locality distribution, region, network, cold starts, reads, errors and percentile separately. No measured claim yet. |
| N06 | Verify portfolio permission, distinguish checks and exercise an escalation during published staffed hours. |
| N07 | Toggle a test category without mutating existing snapshots or opening unsupported workflows. |

## Engineering choices

Keep the existing Material library for adaptive navigation, focus and semantics. Use Flutter state for small transient selections and constructor injection for external dependencies. A foreground location adapter suggests a locality only after a tap. A bounded HTTP call to a Firebase HTTPS function allows public search without native account configuration. Use the Firebase Auth SDK and verified ID tokens for private actions when the account flow is enabled. Keep Firestore and Storage private by default. Add FCM for optional hints, Analytics for approved aggregate events and Crashlytics with redaction and consent before release. No personal data in diagnostic payloads.

Lists build visible items lazily. Keep only the current search in memory. Old results cannot confirm a booking. Serve resized authorized thumbnails with bounded caching once portfolio rights are supported. Benchmark before adding caches, geospatial infrastructure or more packages.
