# 07  Firebase setup

## Local isolation first

Use the same demo project ID throughout. No billing account, service key, production import or real customer data is needed. Use Node 22 or a compatible recent version, npm and a JDK supported by the installed CLI. Check with `java -version`. On this development machine a temporary JDK can be selected with the commands below if present.

```sh
export JAVA_HOME="$PWD/.dart_tool/mithravo-tools/jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
```

Install locked dependencies with `npm ci --prefix functions`. From the project root run `npm --prefix functions test` to start isolated emulators, run tests and stop. For interactive development run `npm --prefix functions run emulators` and in a second terminal `npm --prefix functions run seed`. Seed data must be fictional and constrained to the loopback emulator. Stop with Ctrl+C. A fresh process starts with an empty database.

Use an iOS simulator or Android emulator to reach the local HTTPS function over the development HTTP transport. Never point a physical phone at an arbitrary network host. If discovery fails, check the function name, project ID, port, emulator output and seed step. The CLI may download emulator binaries on first use.

## Connect sign-in to a project

Enable Phone and Google in Firebase Authentication. Register the iOS and Android apps with their final IDs. Put the values below in a local file such as `.env.dev.json`, which Git ignores, then run with `--dart-define=EMULATORS=false --dart-define-from-file=.env.dev.json`. Use a separate file per platform because the app IDs differ.

| Define | Source |
| --- | --- |
| FIREBASE_API_KEY, FIREBASE_APP_ID, FIREBASE_SENDER_ID, FIREBASE_PROJECT_ID | The app's Firebase configuration. |
| GOOGLE_CLIENT_ID | iOS OAuth client. Leave out on Android. |
| GOOGLE_SERVER_CLIENT_ID | Web OAuth client. Required on Android. |

On iOS replace the emulator URL scheme in Info.plist with the reversed iOS client ID, and upload an APNs key for silent phone verification. On Android register the SHA-1 and SHA-256 signing fingerprints. Start with Firebase test phone numbers. Real SMS needs the paid Blaze plan, so restrict SMS regions and set a budget alert first.

## Connected environments still to provision

1. Approve the organization, unique bundle IDs, project owners, billing limits and region. Register Android and iOS separately in each isolated project. Restrict IAM and set alerts before writes.
2. Install FlutterFire CLI when native SDKs are needed. Configure a single environment at a time with its own build settings. Keep generated configuration in the local build or CI secret store. Validate project ID on startup and in deployment jobs.
3. Configure phone auth with test numbers first. Link provider email to the same UID. Require fresh server verification of the linked credentials and operator checks. Test revocation, abuse controls, reauthentication and deletion.
4. Review and test rules, required indexes and backend commands in staging. Use TLS, App Check, rate controls, monitored quotas, least-privilege runtime identity and redacted errors before exposing search.
5. Configure APNs and FCM only with consent. Gate Analytics and Crashlytics on approved disclosure, redaction and collection settings. Prove recovery without notifications.

References include the [Firestore emulator guide](https://firebase.google.com/docs/emulator-suite/connect_firestore) and [rules testing guide](https://firebase.google.com/docs/rules/unit-tests).

If the CLI reports a timeout discovering functions while a simulator boots, start emulators first with `FUNCTIONS_DISCOVERY_TIMEOUT=90 npm --prefix functions run emulators`. Wait for searchOffers to appear before booting the simulator. This changes only the local CLI initialization allowance.
