# FareShare mobile

Flutter UI for the FareShare Android MVP, with iOS runner files ready for later
testing. The screens cover local development identity, groups, country and
currency selection, invitations, expenses, equal and exact split review,
creator-only editing and reversal, balances, offline settlements, and activity.

## Test the whole UI in Chrome

Start the backend in one terminal:

```sh
cd /Users/puneetkumar.gaddi/Documents/Java/Personal/Projects/FareShare/backend
mvn spring-boot:run -Dspring-boot.run.profiles=local
```

Then start Flutter in another terminal:

```sh
cd /Users/puneetkumar.gaddi/Documents/Java/Personal/Projects/FareShare/mobile
/Users/puneetkumar.gaddi/Documents/Java/flutter/bin/flutter run -d chrome --web-hostname=127.0.0.1 --web-port=5173 --dart-define=FARESHARE_LOCAL_API=true
```

Flutter opens Chrome at `http://127.0.0.1:5173`. Enter a fictional email such
as `alice@example.com` to open that user's local test data. Chrome reaches the
API at `http://127.0.0.1:8080`. The backend's `local` profile allows browser
requests from this fixed Flutter origin. Restart Spring Boot after changes to
the CORS configuration. Press `r` in the Flutter terminal to hot reload.

If port 8080 is occupied or the default local H2 database is already open,
start an isolated backend on port 18080 instead:

```sh
cd /Users/puneetkumar.gaddi/Documents/Java/Personal/Projects/FareShare/backend
SERVER_PORT=18080 SPRING_DATASOURCE_URL='jdbc:h2:file:./.local/fareshare-chrome;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE' mvn spring-boot:run -Dspring-boot.run.profiles=local
```

Then add `--dart-define=FARESHARE_API_BASE_URL=http://127.0.0.1:18080` to the
Flutter command above. Use the same browser address, `http://127.0.0.1:5173`.

This tests the same Flutter screens and API flows as Android. Platform-specific
behaviour such as Android invitation links still needs device or emulator
testing.

## Run against the local Spring Boot API

In one terminal:

```sh
cd /Users/puneetkumar.gaddi/Documents/Java/Personal/Projects/FareShare/backend
mvn spring-boot:run -Dspring-boot.run.profiles=local
```

Start an Android emulator. In another terminal:

```sh
cd /Users/puneetkumar.gaddi/Documents/Java/Personal/Projects/FareShare/mobile
/Users/puneetkumar.gaddi/Documents/Java/flutter/bin/flutter devices
/Users/puneetkumar.gaddi/Documents/Java/flutter/bin/flutter run -d <android-device-id> --dart-define=FARESHARE_LOCAL_API=true
```

The default API URL is `http://10.0.2.2:8080`, which reaches the Mac's
loopback address from an Android emulator. Debug Android builds allow this
local HTTP connection. The local sign-in screen asks only for an email and
sends it as `X-Dev-Email`. This **does not authenticate the email owner**.
Use fictional addresses such as `alice@example.com` and `bob@example.com`.
Choose **Leave dev session** from the account menu to switch users.

For a physical Android phone connected by USB, use `adb reverse tcp:8080
tcp:8080`, then run with
`--dart-define=FARESHARE_API_BASE_URL=http://127.0.0.1:8080`. The backend can
keep listening on loopback.

Invitation creation returns a local test link. Copy it, switch to the invited
email address, open **Join with invitation token**, and paste the link. Email
delivery and Android link opening will be connected later.

After a Dart edit, press `r` in the `flutter run` terminal for hot reload or
`R` for hot restart. Run checks with:

```sh
/Users/puneetkumar.gaddi/Documents/Java/flutter/bin/flutter test
/Users/puneetkumar.gaddi/Documents/Java/flutter/bin/flutter analyze
```

## UI-only sign-in preview

```sh
/Users/puneetkumar.gaddi/Documents/Java/flutter/bin/flutter run -d <android-device-id> --dart-define=FARESHARE_PREVIEW=true
```

Use fictional credentials. This mode previews sign-in only and creates no
account or API session.

## Release status

Production email/password and Google authentication still require a validated
provider and Spring Boot credential verification. The UI does not claim that a
preview or local development identity is a real sign-in. Release builds reject
both preview and local identity modes. Invitation email delivery and deep link
handling are also pending. iOS needs a complete Xcode installation before it
can be built and tested on this Mac.
