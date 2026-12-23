# Blood Help

Connects blood donors, people who need blood, and blood banks.

| Folder | What it is |
|---|---|
| [`frontend/`](frontend) | Flutter app |
| [`backend/`](backend) | Firebase: Cloud Functions (TypeScript), Firestore rules and indexes |

## How it fits together

- The app **reads** from Firestore. `backend/firestore.rules` decides who sees what.
- The app never **writes** to Firestore. Every change is a Cloud Function, which
  checks the caller and the input first.
- Medical rules are in one file,
  `backend/functions/src/domain/medical-policy.ts`. **They have not been reviewed
  by a medical professional.** Do that before real use.

```
frontend/lib/
  app/        start-up, dependency setup, choosing the first screen
  core/       shared code: backend client, location, theme, widgets
  features/   one folder per feature: data/ (models, repository), presentation/ (screens)
  main.dart

backend/functions/src/
  domain/     medical rules, dates, types (no Firebase calls)
  modules/    use cases: donors, hospitals, camps, requests
  shared/     input validation, callable wrapper, old-data migration
  index.ts    the list of deployed functions
```

## Data

| Path | Who can read it |
|---|---|
| `donors/{uid}` and `/donations` | That donor |
| `donorDirectory/{uid}`: name, blood group, location to about 1 km | Signed-in users |
| `hospitals/{uid}` | That hospital; everyone signed in once approved |
| `hospitals/{uid}/camps/{id}` | Signed-in users |
| `.../camps/{id}/applicants/{uid}` | That hospital and that donor |
| `bloodRequests/{id}` | Signed-in users |
| `bloodRequests/{id}/private/contact` | The requester and donors who accepted |
| `bloodRequests/{id}/donors/{uid}` | The requester and that donor |

## Run it locally

Needs Flutter 3.24, Node 22 and Java 21.

```sh
cd backend/functions
npm install
npm run serve          # Auth, Firestore and Functions emulators

cd frontend            # in a second terminal
flutter pub get
flutter run --dart-define=EMULATOR_HOST=10.0.2.2   # Android emulator
```

Use `localhost` instead of `10.0.2.2` for the iOS simulator or web. Without
`EMULATOR_HOST` the app uses the production Firebase project.

## Tests

```sh
cd backend/functions && npm test
cd frontend && flutter analyze && flutter test
```

`backend/functions/test/fixtures/app-payloads.json` holds the exact requests the
app sends; both sides are tested against it. After changing a request, run
`UPDATE_FIXTURE=1 flutter test test/backend_contract_test.dart` in `frontend/`,
then the backend tests.

## Going live

The new backend and app must be released together: **the new rules stop the old
app from working.** Cloud Functions need the Firebase Blaze (pay as you go) plan.

The scripts need admin access: run `gcloud auth application-default login`, then
`export GCLOUD_PROJECT=liquidlove-8d454`.

1. Back up Firestore.
2. In `backend/functions`, run `npm run migrate` to see what would be copied from
   the old collections, then `npm run migrate -- --commit`. Old data is not
   changed. Donors must retake the eligibility check, because the old results
   were wrong.
3. Run `npx firebase login`, then `npm run deploy`. If Firebase asks whether to
   delete indexes or functions it does not know, check them first.
4. Run `npm run approve-hospital` to list waiting hospitals, and
   `npm run approve-hospital -- <id>` to approve one. Existing hospitals start as
   waiting too.
5. Release the app.
6. When everything works, delete the old collections: `users`, `hospital`,
   `notifications` and `Donation at VES`. They hold personal and health data.

### App settings

- **Google sign-in:** turn it on in Firebase Authentication, and add the SHA-1 of
  your signing key to the Android app there.
- **Maps key:** the Android key is in `AndroidManifest.xml`. In Google Cloud,
  restrict it to this app and to the Maps SDK.
- **Android release signing:** create `frontend/android/key.properties` with
  `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.
- **App id:** still `com.example.blood_donor`, which the Play Store refuses.
  Register a new id in Firebase, then run `flutterfire configure`.
- **iOS:** add `MAPS_API_KEY=...` to `frontend/ios/Flutter/Secrets.xcconfig`.
  Google sign-in also needs the iOS URL scheme. The iOS build is untested.
