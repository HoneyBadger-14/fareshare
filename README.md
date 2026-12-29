# FareShare

FareShare is a shared-expense app with a Flutter client and a Spring Boot API.

| Directory | Contents |
| --- | --- |
| [`backend/`](backend/) | Java API, Maven build, database migrations, and Postman collection |
| [`mobile/`](mobile/) | Flutter app for Android, iOS, and local Chrome testing |
| [`DESIGN.md`](DESIGN.md) | Application design and architecture |
| [`ActionItems.md`](ActionItems.md) | Project action items |

## Run locally

Start the API with its local H2 profile:

```sh
cd backend
./mvnw spring-boot:run -Dspring-boot.run.profiles=local
```

In another terminal, start the Flutter app in Chrome:

```sh
cd mobile
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=5173 --dart-define=FARESHARE_LOCAL_API=true
```

Open `http://127.0.0.1:5173` and use a fictional email for local testing.
The local identity is for development only and does not verify ownership of
the email address. See the [backend](backend/README.md) and
[mobile](mobile/README.md) READMEs for setup details and limitations.

Keep Neon credentials in `backend/.env.neon`; this file is ignored by Git.
