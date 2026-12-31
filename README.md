# Mithravo

Flutter app for a photography-first local services marketplace. The first working path is **guest discovery** in Gachibowli and Madhapur, Hyderabad. The BRD is a founder-review draft. This is local development, with no live listings or commercial commitments.

## What you can try

Choose a destination manually or ask for a one-time foreground suggestion. Select a session date in India, a 1–50 km radius, an optional total budget and portrait style. The Firebase function filters private Firestore inventory and returns the next matching opening per package, nearest first. Results show duration, inclusions, exclusions, delivery and the travel-inclusive price. The request contains a locality slug, never device coordinates. Open a result to see every upcoming time, the photographer's introduction, languages and experience, and the full terms. That page reads the package again and says so if it has been withdrawn.

Use the Account tab to sign in with a phone code or Google. Adding the second method links it to the same account. Browsing never needs an account. Locally no SMS is sent: read the code in the emulator terminal. The local Google button signs in a fictional visitor.

Signed-in people can open **Offer your services** from their account to draft a photographer profile and first package, then send it for review. Sending needs a verified phone and a Google account. A staff member then approves it or returns it with a note. Approved photographers add open times, manage portfolio photos and can change their terms, which stay unpublished until approved again.

A customer picks a time and sends a request. When the photographer accepts, the time is held for a day while the customer pays. Paying confirms the session. The payment is held until the customer confirms the photos, then the photographer receives it less a 5% fee. Cancelling before the session refunds it in full. Locally this is a test payment and no real money moves.

The switch at the top changes sides. **Book a session** has Explore and Bookings. **Offer services** has Jobs, Availability and Earnings. **Bookings** holds requests, private messages, delivery, one review per completed session, favourites and support. People can compare up to three photographers, share a profile link, and delete their account once nothing is open.

### Try both sides locally

| Sign in as | Phone | What you can do |
|---|---|---|
| Customer | Any other number | Request a session with Anu |
| Anu, a photographer | +91 90000 00001 | Accept, message, deliver, set availability |
| Staff | +91 90000 00009 | Approve sign-ups and photos, answer cases |

These people exist only in the local services. Read each code in the **Start local services** terminal.

The development emulator contains fictional examples only after an explicit seed. At 5 km and ₹2,000 in Gachibowli, with any date and style, Anu and Kiran should appear. Ravi exceeds his own travel limit and Maya exceeds the budget. Madhapur intentionally has no seeded sessions. No real providers, reviews or verification badges are represented.

## Local setup

Use the project root in VS Code with Flutter and Dart extensions. This checkout uses Flutter 3.50.4 and Dart 3.14.4. Set up the target platform with Xcode and a simulator or the Android SDK and an emulator. Use Node 22, npm and JDK 25 for the local Firebase tools. The CLI is installed inside functions. If temporary runtimes from this session exist, select them for each new terminal with the optional exports below.

```sh
export JAVA_HOME="$PWD/.dart_tool/mithravo-tools/jdk/Contents/Home"
export PATH="$PWD/.dart_tool/mithravo-tools/node_modules/.bin:$JAVA_HOME/bin:$PATH"
```

In VS Code, open Run and Debug, choose **Mithravo (local test data)**, pick an iPhone simulator and press F5. This starts and seeds the local services with `tool/start_local.sh` first. The other entry uses the real Firebase project for sign-in and needs `.env.ios.json`. To run by hand instead:

1. Install dependencies and start the services in terminal one.

```sh
flutter doctor -v
flutter pub get
npm ci --prefix functions
npm --prefix functions run emulators
```

2. Wait for the local function to be ready. In terminal two, seed only the emulator and run the app. Replace DEVICE_ID with the device identifier shown by Flutter.

```sh
npm --prefix functions run seed
flutter devices
BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter run -d DEVICE_ID
```

3. Stop the emulators with Ctrl+C. Seed again after a fresh start. Fixtures are under functions/test and excluded from deployment.

The location plugin is configured for foreground access. For Swift Package Manager builds set BYPASS_PERMISSION_LOCATION_ALWAYS=1 before building. The app needs no device location to browse. Android debug uses the emulator host alias 10.0.2.2. The iOS simulator uses loopback. Physical phones need a separately provisioned secure development endpoint.

## Environments

Debug uses the demo-mithravo emulator by default. Debug with an approved remote endpoint requires `--dart-define=EMULATORS=false`, `--dart-define=SEARCH_URL=https://...` for searchOffers and `--dart-define=DETAILS_URL=https://...` for offerDetails. Profile and release builds ignore the emulator flag. Sign-in needs its own settings, listed in the [Firebase setup](docs/07-firebase-setup.md). Without them the Account tab is hidden. Without a configured HTTPS endpoint they show a closed pilot message. No Firebase cloud project, paid services, remote Git repository or signing identities are configured. Keep credentials out of Dart defines, Git and client code.

## How to read the project

- Start with [scope and assumptions](docs/01-business-requirements.md), [quality targets](docs/02-technical-requirements.md), [architecture](docs/03-system-architecture.md), [design](docs/04-ui-ux-design-system.md) and [journeys](docs/05-user-journeys.md).
- Follow `lib/main.dart` into `lib/app`, then `lib/features/discovery/presentation/views/discovery.dart`. Screens that load data follow MVVM: a view listens to a view model beside it in `view_models`. Widgets use shared styling from `lib/core`. Local state holds incomplete form edits. Navigator returns applied choices.
- `lib/features/location` wraps geolocator. `lib/features/discovery/domain/search.dart` formats dates and money with intl. The injected HTTP adapter talks to `functions/index.js` and `functions/search.js`. Read the [schema](docs/06-database-design.md), [Firebase setup](docs/07-firebase-setup.md) and [access controls](docs/08-security-architecture.md) together.
- Continue with [roadmap](docs/09-development-roadmap.md), [testing](docs/10-testing-strategy.md), [release](docs/11-deployment-guide.md), [Git](docs/12-git-workflow.md) and [maintenance](docs/13-maintenance-guide.md).

## Tests

```sh
dart format .
flutter analyze
flutter test
```

Run `npm --prefix functions test`. It starts isolated Auth, Firestore and Storage emulators on the ports in firebase.test.json, so the app can keep running. Permission-denied messages from the negative tests are expected. Check the final pass and failure counts. For the phone journeys run `tool/test_journeys.sh DEVICE_ID`. It starts separate local services with fresh data, so bookings you made by hand are never touched. Add names such as `booking discovery` to run only those.

To check the same Firebase endpoint without booting a device, run `dart run tool/check_search.dart` with the local inventory seeded.

## Troubleshooting

- Connection error after a cold start usually means the emulators are missing, the phone cannot reach loopback or the function is still starting. Confirm ports 5001, 8080 and 9099 and retry. Port 9199 is for Storage tests.
- Empty results after a restart usually mean the database needs the seed. Try any date and style. The seed creates a daytime slot two days ahead.
- If signing, SDK or package resolution fails, check `flutter doctor -v`, the selected Xcode runtime, `node -v` and `java -version`. The optional tools under .dart_tool are disposable and disappear after flutter clean.
- If location is denied, search by destination. Area suggestions use approximate centres and are never an eligibility determination.

## Remaining beta work

Everything runs only against the local services so far. Still open: a connected environment and deployment, push notifications, retention rules and a backup restore, analytics with disclosure, a web page for profile links, QR codes, unread markers, the 20-user search load target, release signing, real-device and screen-reader checks, and a security and legal review. Payments work in test mode only and need a licensed partner. Quotes and other categories belong to later BRD stages. See the roadmap for exit criteria.

## Review material

[Product and design PDF](docs/pdf/mithravo-product-design-foundation.pdf) · [Engineering PDF](docs/pdf/mithravo-engineering-foundation.pdf) · [Discovery preview](docs/screens/discovery.png) · [Location preview](docs/screens/location.png) · [Portrait sessions](docs/screens/portrait-sessions.png) · [Session details preview](docs/screens/details.png) · [Bookings](docs/screens/bookings.png) · [Booking and messages](docs/screens/booking.png) · [Request](docs/screens/request.png) · [Payment](docs/screens/payment.png) · [Jobs](docs/screens/jobs.png) · [Earnings](docs/screens/earnings.png) · [Sign-in preview](docs/screens/account.png)

The fictional listings use [licensed sample photographs](assets/sample_portraits/CREDITS.md) in local debug mode. Tap a sample cover to open it full screen and pinch to zoom. Connected listings show only portfolio photos that staff approved.

The previews are rendered Flutter widgets with the SDK's Roboto and Material fonts at a logical 393 × 852 viewport. They do not establish native device compatibility. To update the two PDF handbooks from the Markdown guides, install Markdown 3.9 and Playwright 1.60 in a Python virtual environment and run `python3 tool/guides.py`. Set CHROME to the Chrome executable if it is outside the standard macOS location.

## Walk through the commits

Run `git log --oneline --decorate` and `git show COMMIT` to inspect a step. Start from the preserved starter (d6b3e22). The initial design and product guides (7b52271) explain why the pilot stays narrow. The shared controls (6a4a69f) show how a sheet returns a selection to the caller. The Firebase function and access tests (d58d6ed) show how the server filters a page. Follow the guest flow commit (0c93848) to see these parts connected. Run the checks above before committing a change.

## Verification record · 31 December 2026

- Formatting and Flutter analysis passed. All 49 Flutter unit and widget tests and 28 Firebase emulator tests passed.
- The standalone Dart client returned Anu and Kiran at the BRD boundaries and no Madhapur offers. An iOS debug simulator build succeeded. One device integration test passed on an iPhone 16 simulator running iOS 18.6 against the seeded local functions, including opening a session and returning to the results.
- Access checks exercise negative policies for Firestore and Storage. Phone and Google sign-in, linking and sign-out passed on the same simulator against the Auth emulator. Real SMS and the native Google screen have not been tested. A photographer draft was saved and reopened there, and sending and taking back an application passed against the local server. A customer and the seeded photographer completed a request, acceptance, test payment, message and refunded cancellation there, followed by account deletion. Location denial was exercised through an injected adapter. Physical GPS and screen-reader testing remain open.
- No Android SDK was detected. Android builds, physical device validation and the proposed load target remain unverified. The initial simulator run encountered a local Functions discovery timeout. Starting the emulators first resolved it. See the Firebase guide for the local timeout setting.
