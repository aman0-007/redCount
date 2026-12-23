# Blood Help

Connects blood donors, people who need blood, and blood banks. Runs on Firebase's
free Spark plan.

| Folder | What it is |
|---|---|
| [`frontend/`](frontend) | Flutter app |
| [`backend/`](backend) | Firestore security rules and indexes, their tests, and the data migration |

## How it fits together

- There is no server. The app reads and writes Firestore directly, because Cloud
  Functions need the paid Blaze plan.
- `backend/firestore.rules` protects the data: it checks who is asking and every
  value they send. Anyone can call Firestore without the app, so **a check that
  is only in the app does not protect anything.**
- Medical rules are in `frontend/lib/core/medical/medical_policy.dart` and,
  enforced, in `firestore.rules`. Change both together. **They have not been
  reviewed by a medical professional.** Do that before real use.
- Donors report their own eligibility answers, so treat them as a first filter.
  The screening at the camp is what counts.

```
frontend/lib/
  app/        start-up, dependency setup, choosing the first screen
  core/       shared code: Firestore writes, medical rules, location, theme, widgets
  features/   one folder per feature: data/ (models, repository), presentation/ (screens)
  main.dart

backend/
  firestore.rules   who can read and write what
  scripts/          copies data from the old app
  tests/            tests for the rules and the migration
```

## Data

| Path | Who can read it |
|---|---|
| `donors/{uid}` | That donor |
| `donorDirectory/{uid}`: name, blood group, location to about 1 km | Signed-in users |
| `hospitals/{uid}` | That hospital; everyone signed in once approved |
| `hospitals/{uid}/camps/{id}` | Signed-in users |
| `.../camps/{id}/applicants/{uid}` | That hospital and that donor |
| `bloodRequests/{id}` | Signed-in users |
| `bloodRequests/{id}/private/contact` | The requester and donors who accepted |
| `bloodRequests/{id}/responses/{uid}` | The requester and that donor |

## Run it locally

Needs Flutter 3.24, Node 22 and Java 21.

```sh
cd backend
npm install
npm run emulators      # Auth and Firestore

cd frontend            # in a second terminal
flutter pub get
flutter run --dart-define=EMULATOR_HOST=10.0.2.2   # Android emulator
```

Use `localhost` instead of `10.0.2.2` for the iOS simulator or web. Without
`EMULATOR_HOST` the app uses the production Firebase project.

To approve a hospital locally, open the emulator page at http://localhost:4000 and
set its `status` to `approved`.

## Tests

```sh
cd backend && npm test
cd frontend && flutter analyze && flutter test
```

`integration_test/` runs every write in the app against the real rules. Start the
emulators and an Android emulator, then in `frontend/`:

```sh
flutter test integration_test --dart-define=EMULATOR_HOST=10.0.2.2
```

## Going live

The new rules and app must be released together: **the new rules stop the old app
from working.**

The migration needs admin access: run `gcloud auth application-default login`, then
`export GCLOUD_PROJECT=liquidlove-8d454`.

1. Back up Firestore.
2. In `backend`, run `npm run migrate` to see what would be copied from
   the old collections, then `npm run migrate -- --commit`. Old data is not
   changed. Donors must retake the eligibility check, because the old results
   were wrong.
3. Run `npx firebase login`, then `npm run deploy`. If Firebase asks whether to
   delete indexes it does not know, check them first.
4. Approve hospitals (see below). Existing hospitals start as waiting too.
5. Release the app.
6. When everything works, delete the old collections: `users`, `hospital`,
   `notifications` and `Donation at VES`. They hold personal and health data.

### Approving a hospital

In the Firebase console, open Firestore, then `hospitals`, then the hospital, and
change `status` from `pending` to `approved` (or `rejected`). Check first that the
hospital is real: approved hospitals can see the details of donors who apply.

### Free plan limits

Firestore's free quota is 50,000 reads, 20,000 writes and 1 GiB of storage, and
reads and writes start again each day. Every item shown in a list counts as a
read. When a limit is reached the app stops loading until the next day; nothing
is charged. The Firebase console shows the usage.

Maps come from OpenStreetMap, free and without a key. Its shared server is meant
for light use, so if the app grows, change the address in
`frontend/lib/core/location/location_picker_page.dart` to a map provider.

### App settings

- **Google sign-in:** turn it on in Firebase Authentication, and add the SHA-1 of
  your signing key to the Android app there.
- **Old Maps key:** the app no longer uses it, but it is still in the Git history.
  Delete it in Google Cloud.
- **Android release signing:** create `frontend/android/key.properties` with
  `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.
- **App id:** still `com.example.blood_donor`, which the Play Store refuses.
  Register a new id in Firebase, then run `flutterfire configure`.
  Also change it in `location_picker_page.dart`.
- **iOS:** Google sign-in needs the iOS URL scheme. The iOS build is untested.
