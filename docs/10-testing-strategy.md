# 10  Testing strategy

From the root run `dart format .`, `flutter analyze` and `flutter test` after each implementation milestone. Run a single file with `flutter test test/widget_test.dart`. Run device tests with `flutter test integration_test -d DEVICE_ID` after starting a simulator. Reproduce the error at the failing layer before changing code. A passing widget test cannot establish platform permission behaviour.

## Acceptance matrix

| Area | Examples to verify |
| --- | --- |
| Location | Manual entry, unsupported place, permission refused or permanently denied, poor accuracy, foreground only, no coordinates in payload. |
| Discovery | Boundaries at 1 and 50 km. BRD example at 5 km and ₹2,000 must include Anu and Kiran, exclude Ravi and Maya. Time off, stale starts, disabled categories and unchecked providers excluded. |
| Accessibility | 320 logical pixels wide, large fonts, keyboard insets, focus, screen-reader labels, contrast, reduced motion and physical-device review. |
| Backend | Run the Firebase guide's emulator command. Anonymous and signed-in direct access, forged privileges, private media and unauthenticated writes must fail. |
| Accounts | Test phone verification, retries, linking email, revoked tokens, dual modes, suspension, self-booking and account deletion. |
| Lifecycle | Duplicate request, two overlapping acceptances, changed price, staffed expiry, decline, withdrawal, cancellation, rebooking, delivery dispute, one eligible review and push-off recovery. |
| Resilience | Slow/offline search, retry without losing choices, pagination errors, kill and resume mid-request, no duplicate actions and backup restore. |
| Performance | Seed synthetic offers outside real projects, measure p95 and reads under the N05 workload. Profile low-memory Android and iOS scrolling in profile mode. |

## Reporting

Record device, OS, SDK, exact commands and counts. Keep emulator-only fixtures separate. Check screenshots against the design guide. A failed or unexecuted check remains open. Use the README verification record for executed checks. Do not treat future matrix entries as results.

## Short feedback loop

After seeding the local service, run `dart run tool/check_search.dart`. It exercises the same HTTP client and decoding as the app, including a second search for the empty locality. This separates server and transport failures from simulator issues. Review the discovery and location screenshots in docs/screens alongside the device test.

## Foundation results · 31 December 2026

Flutter 3.50.4 and Dart 3.14.4 passed analysis and 49 unit and widget tests. Twenty-eight Firebase tests passed against the local suite. A seeded guest search, session details and empty-result reset passed on the iPhone 16 simulator with iOS 18.6. Phone and Google sign-in, a photographer draft and a full request between two people passed on a simulator against the local services. Competing acceptances passed at the server. Android SDK unavailable. Native GPS, physical devices, assistive technology, real SMS, native Google sign-in, load and restore still require verification.
